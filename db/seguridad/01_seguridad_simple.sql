-- =========================================================================
-- RutasVenezuela - SEGURIDAD SIMPLE EN ORACLE (Segun apuntes de clase)
--   1. Vistas de seguridad (ocultan columnas sensibles: contrasena, cuenta bancaria, datos medicos)
--   2. Roles y privilegios DCL (CREATE ROLE, GRANT en vistas/tablas/columnas/SP, REVOKE)
--   3. Auditoria simple (Audit Trail: tabla AUDITORIA_SEGURIDAD + triggers)
-- Script 100% aditivo e idempotente; NO modifica scripts m1/m2/m3 ni tests.
-- =========================================================================

-- -------------------------------------------------------------------------
-- 0. LIMPIEZA DE OBJETOS COMPLEJOS PREVIOS (si existian)
-- -------------------------------------------------------------------------
BEGIN
  FOR f IN (
    SELECT object_name, object_type FROM user_objects
    WHERE object_name IN ('FN_RV_CONTEXTO_ROL', 'FN_RV_CONTEXTO_USUARIO_ID', 'FN_RV_CONTEXTO_IDENT', 'FN_RV_NIVEL_CLEARANCE', 'FN_VPD_POLITICA_RECORRIDO')
  ) LOOP
    EXECUTE IMMEDIATE 'DROP ' || f.object_type || ' ' || f.object_name;
  END LOOP;
  FOR v IN (
    SELECT view_name FROM user_views
    WHERE view_name IN ('VW_SEG_USUARIO_PUBLICO', 'VW_SEG_VISITANTE_SEGURO', 'VW_SEG_COMERCIO_PUBLICO', 'VW_SEG_RECORRIDOS_PROPIOS', 'VW_SEG_CREDENCIALES_PROPIAS', 'VW_SEG_AUDITORIA')
  ) LOOP
    EXECUTE IMMEDIATE 'DROP VIEW ' || v.view_name;
  END LOOP;
  BEGIN
    EXECUTE IMMEDIATE 'DROP ROLE rol_auditor_sec';
  EXCEPTION
    WHEN OTHERS THEN NULL;
  END;
END;
/

-- -------------------------------------------------------------------------
-- 1. AUDITORIA SIMPLE (Audit Trail - Pag. 9)
--    El administrador institucional ve quien hizo cada accion en el sistema.
-- -------------------------------------------------------------------------
DECLARE
  v_existe NUMBER;
  v_col_old NUMBER;
BEGIN
  SELECT COUNT(*) INTO v_existe FROM user_tables WHERE table_name = 'AUDITORIA_SEGURIDAD';
  IF v_existe > 0 THEN
    SELECT COUNT(*) INTO v_col_old
    FROM user_tab_columns
    WHERE table_name = 'AUDITORIA_SEGURIDAD' AND column_name = 'CLASIFICACIONNIVEL';
    IF v_col_old > 0 THEN
      EXECUTE IMMEDIATE 'DROP TABLE AUDITORIA_SEGURIDAD PURGE';
      v_existe := 0;
    END IF;
  END IF;

  IF v_existe = 0 THEN
    EXECUTE IMMEDIATE '
      CREATE TABLE AUDITORIA_SEGURIDAD (
        idAuditoria NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
        fechaHora   TIMESTAMP DEFAULT SYSTIMESTAMP NOT NULL,
        idUsuario   NUMBER,
        rolActor    VARCHAR2(30),
        evento      VARCHAR2(60) NOT NULL,
        recurso     VARCHAR2(120) NOT NULL,
        resultado   VARCHAR2(20) NOT NULL,
        detalle     VARCHAR2(400),
        ipOrigen    VARCHAR2(45),
        CONSTRAINT ck_aud_res CHECK (resultado IN (''EXITO'', ''DENEGADO'', ''ERROR''))
      )';
  END IF;
END;
/

CREATE OR REPLACE PROCEDURE sp_registrar_auditoria(
  p_id_usuario IN NUMBER,
  p_rol        IN VARCHAR2,
  p_evento     IN VARCHAR2,
  p_recurso    IN VARCHAR2,
  p_resultado  IN VARCHAR2,
  p_detalle    IN VARCHAR2,
  p_ip         IN VARCHAR2 DEFAULT NULL
) IS
  PRAGMA AUTONOMOUS_TRANSACTION;
BEGIN
  INSERT INTO AUDITORIA_SEGURIDAD (
    idUsuario, rolActor, evento, recurso, resultado, detalle, ipOrigen
  ) VALUES (
    p_id_usuario,
    COALESCE(p_rol, 'PUBLICO'),
    SUBSTR(COALESCE(p_evento, 'EVENTO'), 1, 60),
    SUBSTR(COALESCE(p_recurso, 'SISTEMA'), 1, 120),
    CASE WHEN p_resultado IN ('EXITO', 'DENEGADO', 'ERROR') THEN p_resultado ELSE 'EXITO' END,
    SUBSTR(p_detalle, 1, 400),
    SUBSTR(p_ip, 1, 45)
  );
  COMMIT;
EXCEPTION
  WHEN OTHERS THEN
    ROLLBACK;
END;
/

-- Triggers de auditoria en BD sobre operaciones criticas
CREATE OR REPLACE TRIGGER trg_audit_seg_hito
AFTER INSERT OR UPDATE OR DELETE ON Hito
FOR EACH ROW
DECLARE
  v_ev VARCHAR2(20);
BEGIN
  v_ev := CASE WHEN INSERTING THEN 'BD_INSERT' WHEN UPDATING THEN 'BD_UPDATE' ELSE 'BD_DELETE' END;
  sp_registrar_auditoria(NULL, 'BD_TRIGGER', v_ev, 'HITO', 'EXITO', 'Hito: ' || COALESCE(:NEW.nombreH, :OLD.nombreH));
END;
/

CREATE OR REPLACE TRIGGER trg_audit_seg_incidencia
AFTER INSERT OR UPDATE ON Incidencia
FOR EACH ROW
DECLARE
  v_ev VARCHAR2(20);
BEGIN
  v_ev := CASE WHEN INSERTING THEN 'BD_INSERT' ELSE 'BD_UPDATE' END;
  sp_registrar_auditoria(:NEW.idUsuario, 'BD_TRIGGER', v_ev, 'INCIDENCIA', 'EXITO', 'Incidencia #' || TO_CHAR(:NEW.numReporte) || ' (' || :NEW.estadoOperativo || ')');
END;
/

CREATE OR REPLACE TRIGGER trg_audit_seg_credencial
AFTER INSERT OR UPDATE ON CredencialAcceso
FOR EACH ROW
DECLARE
  v_ev VARCHAR2(20);
BEGIN
  v_ev := CASE WHEN INSERTING THEN 'BD_INSERT' ELSE 'BD_UPDATE' END;
  sp_registrar_auditoria(NULL, 'BD_TRIGGER', v_ev, 'CREDENCIAL', 'EXITO', 'Credencial ' || :NEW.codCredencial || ' (' || :NEW.estado || ')');
END;
/

CREATE OR REPLACE TRIGGER trg_audit_seg_usuario
AFTER INSERT OR UPDATE OF contrasena ON Usuario
FOR EACH ROW
DECLARE
  v_ev VARCHAR2(25);
BEGIN
  v_ev := CASE WHEN INSERTING THEN 'CUENTA_CREADA' ELSE 'CLAVE_ACTUALIZADA' END;
  sp_registrar_auditoria(:NEW.id, 'SISTEMA', v_ev, 'USUARIO', 'EXITO', 'Usuario ID=' || TO_CHAR(:NEW.id));
END;
/

-- -------------------------------------------------------------------------
-- 2. VISTAS POR SEGURIDAD (Pag. 1, 7 y 8: ocultar columnas sensibles)
-- -------------------------------------------------------------------------

-- Oculta Usuario.contrasena (solo muestra id)
CREATE OR REPLACE VIEW V_SEG_USUARIOS AS
SELECT id
FROM Usuario;
/

-- Oculta telefono de emergencia y grupo sanguineo del visitante
CREATE OR REPLACE VIEW V_SEG_VISITANTES_PUBLICO AS
SELECT docIdentidad,
       nombres,
       apellidos,
       paisOrigen,
       idiomaNativo,
       idUsuario
FROM Visitante;
/

-- Oculta cuenta bancaria y permiso sanitario del comercio
CREATE OR REPLACE VIEW V_SEG_COMERCIOS_PUBLICO AS
SELECT rifJ,
       razonSocial,
       categoria,
       horario,
       aforo,
       idUsuario
FROM Comercio;
/

-- Informacion publica de guias certificados
CREATE OR REPLACE VIEW V_SEG_GUIAS_PUBLICO AS
SELECT codLicencia,
       nroRegistro,
       acreditacion,
       anosTrayectoria,
       tarifa,
       zona,
       idUsuario
FROM Guia;
/

-- Oculta idUsuario de quien reporto la incidencia
CREATE OR REPLACE VIEW V_SEG_INCIDENCIAS_PUBLICO AS
SELECT numReporte,
       descripcion,
       fechaDeteccion,
       horaDeteccion,
       fechaEstimadaResolucion,
       nivelSeveridad,
       estadoOperativo,
       idV,
       nombreH,
       nombreP,
       nombreMH,
       nombreEH
FROM Incidencia;
/

-- Vista de hitos operativos disponibles para visitantes
CREATE OR REPLACE VIEW V_SEG_HITOS_DISPONIBLES AS
SELECT nombreH,
       nombreP,
       nombreM,
       nombreE,
       libreAcceso,
       latitud,
       longitud,
       elevacion
FROM Hito
WHERE estadoOperativo = 'disponible';
/

-- -------------------------------------------------------------------------
-- 3. ROLES RBAC Y PRIVILEGIOS DCL (GRANT / REVOKE - Pag. 7 y 8)
-- -------------------------------------------------------------------------
DECLARE
  PROCEDURE ensure_role(p_name VARCHAR2) IS
  BEGIN
    EXECUTE IMMEDIATE 'CREATE ROLE ' || p_name;
  EXCEPTION
    WHEN OTHERS THEN
      IF SQLCODE != -1921 THEN RAISE; END IF;
  END;
BEGIN
  ensure_role('rol_publico');
  ensure_role('rol_visitante');
  ensure_role('rol_guia');
  ensure_role('rol_comercio');
  ensure_role('rol_institucion');
END;
/

-- 3.1 Lectura sobre vistas seguras y catalogos publicos (rol_publico)
GRANT SELECT ON Estado TO rol_publico;
GRANT SELECT ON Municipio TO rol_publico;
GRANT SELECT ON Parroquia TO rol_publico;
GRANT SELECT ON Categoria TO rol_publico;
GRANT SELECT ON Horario TO rol_publico;
GRANT SELECT ON Evento TO rol_publico;
GRANT SELECT ON esSedeDe TO rol_publico;
GRANT SELECT ON Pertenece TO rol_publico;
GRANT SELECT ON PuntoAnclaje TO rol_publico;
GRANT SELECT ON Via TO rol_publico;
GRANT SELECT ON Modos TO rol_publico;
GRANT SELECT ON ParadaTransporte TO rol_publico;
GRANT SELECT ON Equipamiento TO rol_publico;
GRANT SELECT ON LocalizadaEn TO rol_publico;
GRANT SELECT ON AllegadaA TO rol_publico;
GRANT SELECT ON Ruta TO rol_publico;
GRANT SELECT ON RutaFija TO rol_publico;
GRANT SELECT ON SeConformaPor TO rol_publico;
GRANT SELECT ON EsTransbordoDe TO rol_publico;
GRANT SELECT ON V_SEG_USUARIOS TO rol_publico;
GRANT SELECT ON V_SEG_VISITANTES_PUBLICO TO rol_publico;
GRANT SELECT ON V_SEG_COMERCIOS_PUBLICO TO rol_publico;
GRANT SELECT ON V_SEG_GUIAS_PUBLICO TO rol_publico;
GRANT SELECT ON V_SEG_INCIDENCIAS_PUBLICO TO rol_publico;
GRANT SELECT ON V_SEG_HITOS_DISPONIBLES TO rol_publico;

-- Herencia de lectura publica hacia los 4 roles
GRANT rol_publico TO rol_visitante;
GRANT rol_publico TO rol_guia;
GRANT rol_publico TO rol_comercio;
GRANT rol_publico TO rol_institucion;

-- 3.2 Rol Visitante: rutas propias, recorridos, canjes, evaluaciones y SPs
GRANT SELECT, INSERT, UPDATE, DELETE ON RutaDinamica TO rol_visitante;
GRANT INSERT, DELETE ON SeDesplegaEn TO rol_visitante;
GRANT SELECT, INSERT, UPDATE, DELETE ON Recorrido TO rol_visitante;
GRANT SELECT, INSERT, UPDATE, DELETE ON Evaluacion TO rol_visitante;
GRANT SELECT, INSERT, DELETE ON pasaPor TO rol_visitante;
GRANT SELECT, INSERT, DELETE ON canjea TO rol_visitante;
GRANT SELECT, INSERT, DELETE ON eAccesibilidad TO rol_visitante;
GRANT INSERT ON Incidencia TO rol_visitante;
GRANT SELECT, INSERT ON CredencialAcceso TO rol_visitante;
GRANT UPDATE (nombres, apellidos, tlfEmergencia, gSanguineo, paisOrigen, idiomaNativo) ON Visitante TO rol_visitante;
GRANT SELECT ON Experiencia TO rol_visitante;
GRANT SELECT ON incluye TO rol_visitante;

-- 3.3 Rol Guia: perfil, especialidades, idiomas, incidencias y consultas
GRANT UPDATE (acreditacion, anosTrayectoria, tarifa, zona) ON Guia TO rol_guia;
GRANT SELECT, INSERT, DELETE ON especialidades TO rol_guia;
GRANT SELECT, INSERT, DELETE ON idiomas TO rol_guia;
GRANT INSERT ON Incidencia TO rol_guia;
GRANT SELECT ON Experiencia TO rol_guia;
GRANT SELECT ON incluye TO rol_guia;
GRANT SELECT ON CredencialAcceso TO rol_guia;
GRANT SELECT ON Adscribe TO rol_guia;

-- 3.4 Rol Comercio: experiencias propias + UPDATE por columna en CredencialAcceso
GRANT SELECT, INSERT, UPDATE, DELETE ON Experiencia TO rol_comercio;
GRANT SELECT, INSERT, DELETE ON incluye TO rol_comercio;
GRANT SELECT ON CredencialAcceso TO rol_comercio;
GRANT UPDATE (estado, hora) ON CredencialAcceso TO rol_comercio;
GRANT UPDATE (razonSocial, categoria, horario, aforo, nroPSanitario, cuentaBancariaI) ON Comercio TO rol_comercio;

-- 3.5 Rol Institucion: administracion territorial, hitos, rutas oficiales, incidencias y auditoria
GRANT SELECT, INSERT, UPDATE, DELETE ON Estado TO rol_institucion;
GRANT SELECT, INSERT, UPDATE, DELETE ON Municipio TO rol_institucion;
GRANT SELECT, INSERT, UPDATE, DELETE ON Parroquia TO rol_institucion;
GRANT SELECT, INSERT, UPDATE, DELETE ON Categoria TO rol_institucion;
GRANT SELECT, INSERT, UPDATE, DELETE ON Hito TO rol_institucion;
GRANT SELECT, INSERT, UPDATE, DELETE ON Horario TO rol_institucion;
GRANT SELECT, INSERT, UPDATE, DELETE ON Evento TO rol_institucion;
GRANT INSERT, DELETE ON esSedeDe TO rol_institucion;
GRANT INSERT, DELETE ON Pertenece TO rol_institucion;
GRANT SELECT, INSERT, UPDATE, DELETE ON PuntoAnclaje TO rol_institucion;
GRANT SELECT, INSERT, UPDATE, DELETE ON Ruta TO rol_institucion;
GRANT SELECT, INSERT, UPDATE, DELETE ON RutaFija TO rol_institucion;
GRANT INSERT, DELETE ON SeConformaPor TO rol_institucion;
GRANT INSERT, DELETE ON EsTransbordoDe TO rol_institucion;
GRANT INSERT, DELETE ON Adscribe TO rol_institucion;
GRANT SELECT, INSERT, UPDATE, DELETE ON Via TO rol_institucion;
GRANT INSERT, DELETE ON Modos TO rol_institucion;
GRANT SELECT, INSERT, UPDATE, DELETE ON ParadaTransporte TO rol_institucion;
GRANT INSERT, DELETE ON Equipamiento TO rol_institucion;
GRANT INSERT, DELETE ON LocalizadaEn TO rol_institucion;
GRANT INSERT, DELETE ON AllegadaA TO rol_institucion;
GRANT SELECT, INSERT ON Incidencia TO rol_institucion;
GRANT UPDATE (nivelSeveridad, estadoOperativo, fechaVerificacion, rifIVerifica, fechaCierre, rifICierra, fechaNuevaProrroga, justificacionProrroga) ON Incidencia TO rol_institucion;
GRANT SELECT ON AUDITORIA_SEGURIDAD TO rol_institucion;

-- 3.6 Privilegios EXECUTE sobre Stored Procedures y Functions por rol (Pag. 7)
BEGIN
  FOR obj IN (
    SELECT object_name FROM user_objects
    WHERE object_type IN ('PROCEDURE', 'FUNCTION')
      AND object_name IN (
        'SP_CREAR_RUTA_DINAMICA', 'SP_ACTUALIZAR_RUTA', 'SP_AGREGAR_HITO_RUTA',
        'SP_QUITAR_HITO_RUTA', 'SP_REORDENAR_HITO_RUTA', 'SP_ELIMINAR_RUTA_DINAMICA',
        'SP_INICIAR_RECORRIDO', 'SP_COMPLETAR_RECORRIDO', 'SP_REPORTAR_INCIDENCIA',
        'FN_DISTANCIA_3D', 'FN_HITO_DISPONIBLE_HOY', 'FN_RUTA_OPERATIVA',
        'FN_CONTAR_INCIDENCIAS_RUTA', 'FN_RUTA_ACCESIBLE', 'FN_PUNTUACION_RECOMENDACION'
      )
  ) LOOP
    EXECUTE IMMEDIATE 'GRANT EXECUTE ON ' || obj.object_name || ' TO rol_visitante';
  END LOOP;

  FOR obj IN (
    SELECT object_name FROM user_objects
    WHERE object_type IN ('PROCEDURE', 'FUNCTION')
      AND object_name IN (
        'SP_REGISTRAR_TERRITORIO', 'SP_REGISTRAR_HITO', 'SP_ACTUALIZAR_HITO',
        'SP_ACTUALIZAR_ANCLAJE', 'SP_ELIMINAR_O_BAJA_HITO', 'SP_CREAR_RUTA_FIJA',
        'SP_ASIGNAR_GUIA_RUTA', 'SP_REGISTRAR_VIA', 'SP_ACTUALIZAR_VIA', 'SP_ELIMINAR_VIA',
        'SP_REGISTRAR_PARADA', 'SP_ACTUALIZAR_PARADA', 'SP_ELIMINAR_PARADA',
        'SP_VERIFICAR_INCIDENCIA', 'SP_PRORROGAR_INCIDENCIA', 'SP_CERRAR_INCIDENCIA'
      )
  ) LOOP
    EXECUTE IMMEDIATE 'GRANT EXECUTE ON ' || obj.object_name || ' TO rol_institucion';
  END LOOP;
END;
/

-- Ejemplo de REVOKE para garantizar minimo privilegio (ningun visitante/guia/comercio puede consultar AUDITORIA_SEGURIDAD)
GRANT SELECT ON AUDITORIA_SEGURIDAD TO rol_guia;
REVOKE SELECT ON AUDITORIA_SEGURIDAD FROM rol_guia;
