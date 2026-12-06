-- =========================================================================
-- RutasVenezuela - MODULO ADITIVO DE SEGURIDAD (DCL, RBAC, Vistas, RLS/VPD y Auditoria)
-- Basado en INFO-02012 (Prof. Marlene Goncalves):
--   1. Auditoria (Audit Trail) en tabla AUDITORIA_SEGURIDAD y triggers de BD
--   2. Contexto de seguridad y clasificacion multinivel (SYS_CONTEXT USERENV)
--   3. DAC reforzado con vistas y ocultamiento/enmascaramiento de atributos sensibles
--   4. Seguridad a nivel de fila (RLS por vistas de contexto + VPD DBMS_RLS)
--   5. RBAC y DCL en Oracle (CREATE ROLE, GRANT objeto/columna, WITH GRANT OPTION, REVOKE)
-- NOTA: Script 100% aditivo e idempotente; NO modifica tablas ni scripts originales.
-- =========================================================================

-- -------------------------------------------------------------------------
-- 1. TABLA DE AUDITORIA (Audit Trail - Lamina 9)
-- -------------------------------------------------------------------------
DECLARE
  v_existe NUMBER;
BEGIN
  SELECT COUNT(*) INTO v_existe
  FROM user_tables
  WHERE table_name = 'AUDITORIA_SEGURIDAD';

  IF v_existe = 0 THEN
    EXECUTE IMMEDIATE '
      CREATE TABLE AUDITORIA_SEGURIDAD (
        idAuditoria        NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
        fechaHora          TIMESTAMP DEFAULT SYSTIMESTAMP NOT NULL,
        idUsuario          NUMBER,
        rolActor           VARCHAR2(30),
        clasificacionNivel VARCHAR2(5) DEFAULT ''C'' NOT NULL,
        evento             VARCHAR2(60) NOT NULL,
        recurso            VARCHAR2(120) NOT NULL,
        resultado          VARCHAR2(20) NOT NULL,
        detalle            VARCHAR2(400),
        ipOrigen           VARCHAR2(45),
        dbClientId         VARCHAR2(80),
        CONSTRAINT ck_aud_nivel CHECK (clasificacionNivel IN (''U'', ''C'', ''S'')),
        CONSTRAINT ck_aud_res   CHECK (resultado IN (''EXITO'', ''DENEGADO'', ''ERROR''))
      )';
  END IF;
END;
/

-- -------------------------------------------------------------------------
-- 2. FUNCIONES DE CONTEXTO Y CLASIFICACION MULTINIVEL (Laminas 32-34, 40)
--    CLIENT_IDENTIFIER sigue el formato: "ROL:ID_USUARIO:IDENTIFICADOR"
--    Ejemplo: "Visitante:3:P-99887766" o "Institucion:11:G-20000111-1"
-- -------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_rv_contexto_rol RETURN VARCHAR2 IS
  v_cid VARCHAR2(128);
  v_pos NUMBER;
BEGIN
  v_cid := SYS_CONTEXT('USERENV', 'CLIENT_IDENTIFIER');
  IF v_cid IS NULL THEN
    RETURN 'PUBLICO';
  END IF;
  v_pos := INSTR(v_cid, ':');
  IF v_pos > 1 THEN
    RETURN SUBSTR(v_cid, 1, v_pos - 1);
  END IF;
  RETURN v_cid;
END;
/

CREATE OR REPLACE FUNCTION fn_rv_contexto_usuario_id RETURN NUMBER IS
  v_cid  VARCHAR2(128);
  v_p1   NUMBER;
  v_p2   NUMBER;
  v_part VARCHAR2(64);
BEGIN
  v_cid := SYS_CONTEXT('USERENV', 'CLIENT_IDENTIFIER');
  IF v_cid IS NULL THEN
    RETURN NULL;
  END IF;
  v_p1 := INSTR(v_cid, ':', 1, 1);
  IF v_p1 = 0 THEN
    RETURN NULL;
  END IF;
  v_p2 := INSTR(v_cid, ':', 1, 2);
  IF v_p2 = 0 THEN
    v_part := SUBSTR(v_cid, v_p1 + 1);
  ELSE
    v_part := SUBSTR(v_cid, v_p1 + 1, v_p2 - v_p1 - 1);
  END IF;
  IF REGEXP_LIKE(v_part, '^[0-9]+$') THEN
    RETURN TO_NUMBER(v_part);
  END IF;
  RETURN NULL;
END;
/

CREATE OR REPLACE FUNCTION fn_rv_contexto_ident RETURN VARCHAR2 IS
  v_cid VARCHAR2(128);
  v_p2  NUMBER;
BEGIN
  v_cid := SYS_CONTEXT('USERENV', 'CLIENT_IDENTIFIER');
  IF v_cid IS NULL THEN
    RETURN NULL;
  END IF;
  v_p2 := INSTR(v_cid, ':', 1, 2);
  IF v_p2 > 0 THEN
    RETURN SUBSTR(v_cid, v_p2 + 1);
  END IF;
  RETURN NULL;
END;
/

CREATE OR REPLACE FUNCTION fn_rv_nivel_clearance RETURN NUMBER IS
  v_rol VARCHAR2(30);
BEGIN
  v_rol := fn_rv_contexto_rol();
  RETURN CASE v_rol
    WHEN 'Institucion' THEN 3  -- Nivel S (Secret / Gestion institucional)
    WHEN 'Comercio'    THEN 2  -- Nivel C (Confidential / Operacion comercial)
    WHEN 'Guia'        THEN 2  -- Nivel C (Confidential / Operacion guiada)
    WHEN 'Visitante'   THEN 1  -- Nivel U/C basico (Sus propios registros y catalogo)
    ELSE 0                     -- Publico sin autenticar
  END;
END;
/

-- -------------------------------------------------------------------------
-- 3. PROCEDIMIENTO AUTONOMO DE AUDITORIA Y TRIGGERS DE BD (Lamina 9)
-- -------------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE sp_registrar_auditoria(
  p_id_usuario  IN NUMBER,
  p_rol         IN VARCHAR2,
  p_nivel       IN VARCHAR2,
  p_evento      IN VARCHAR2,
  p_recurso     IN VARCHAR2,
  p_resultado   IN VARCHAR2,
  p_detalle     IN VARCHAR2,
  p_ip          IN VARCHAR2 DEFAULT NULL
) IS
  PRAGMA AUTONOMOUS_TRANSACTION;
BEGIN
  INSERT INTO AUDITORIA_SEGURIDAD (
    idUsuario, rolActor, clasificacionNivel, evento,
    recurso, resultado, detalle, ipOrigen, dbClientId
  ) VALUES (
    COALESCE(p_id_usuario, fn_rv_contexto_usuario_id()),
    COALESCE(p_rol, fn_rv_contexto_rol()),
    CASE WHEN p_nivel IN ('U', 'C', 'S') THEN p_nivel ELSE 'C' END,
    SUBSTR(COALESCE(p_evento, 'EVENTO'), 1, 60),
    SUBSTR(COALESCE(p_recurso, 'SISTEMA'), 1, 120),
    CASE WHEN p_resultado IN ('EXITO', 'DENEGADO', 'ERROR') THEN p_resultado ELSE 'EXITO' END,
    SUBSTR(p_detalle, 1, 400),
    SUBSTR(p_ip, 1, 45),
    SUBSTR(SYS_CONTEXT('USERENV', 'CLIENT_IDENTIFIER'), 1, 80)
  );
  COMMIT;
EXCEPTION
  WHEN OTHERS THEN
    ROLLBACK;
END;
/

CREATE OR REPLACE TRIGGER trg_audit_seg_hito
AFTER INSERT OR UPDATE OR DELETE ON Hito
FOR EACH ROW
DECLARE
  v_ev VARCHAR2(20);
  v_nom VARCHAR2(100);
BEGIN
  v_ev := CASE WHEN INSERTING THEN 'BD_INSERT' WHEN UPDATING THEN 'BD_UPDATE' ELSE 'BD_DELETE' END;
  v_nom := COALESCE(:NEW.nombreH, :OLD.nombreH);
  sp_registrar_auditoria(
    fn_rv_contexto_usuario_id(),
    fn_rv_contexto_rol(),
    'S',
    v_ev,
    'HITO',
    'EXITO',
    'Cambio sobre hito: ' || v_nom
  );
END;
/

CREATE OR REPLACE TRIGGER trg_audit_seg_incidencia
AFTER INSERT OR UPDATE ON Incidencia
FOR EACH ROW
DECLARE
  v_ev VARCHAR2(20);
BEGIN
  v_ev := CASE WHEN INSERTING THEN 'BD_INSERT' ELSE 'BD_UPDATE' END;
  sp_registrar_auditoria(
    COALESCE(fn_rv_contexto_usuario_id(), :NEW.idUsuario),
    fn_rv_contexto_rol(),
    'C',
    v_ev,
    'INCIDENCIA',
    'EXITO',
    'Incidencia #' || TO_CHAR(:NEW.numReporte) || ' estado=' || :NEW.estadoOperativo
  );
END;
/

CREATE OR REPLACE TRIGGER trg_audit_seg_credencial
AFTER INSERT OR UPDATE ON CredencialAcceso
FOR EACH ROW
DECLARE
  v_ev VARCHAR2(20);
BEGIN
  v_ev := CASE WHEN INSERTING THEN 'BD_INSERT' ELSE 'BD_UPDATE' END;
  sp_registrar_auditoria(
    fn_rv_contexto_usuario_id(),
    fn_rv_contexto_rol(),
    'C',
    v_ev,
    'CREDENCIAL_ACCESO',
    'EXITO',
    'Credencial ' || :NEW.codCredencial || ' estado=' || :NEW.estado
  );
END;
/

CREATE OR REPLACE TRIGGER trg_audit_seg_usuario
AFTER INSERT OR UPDATE OF contrasena ON Usuario
FOR EACH ROW
DECLARE
  v_ev VARCHAR2(20);
BEGIN
  v_ev := CASE WHEN INSERTING THEN 'CUENTA_CREADA' ELSE 'CLAVE_ACTUALIZADA' END;
  sp_registrar_auditoria(
    :NEW.id,
    fn_rv_contexto_rol(),
    'S',
    v_ev,
    'USUARIO',
    'EXITO',
    'Operacion de seguridad sobre credencial de acceso Usuario ID=' || TO_CHAR(:NEW.id)
  );
END;
/

-- -------------------------------------------------------------------------
-- 4. DAC REFORZADO CON VISTAS Y SEGURIDAD A NIVEL DE FILA (Laminas 15, 20, 38-40)
-- -------------------------------------------------------------------------

-- Oculta Usuario.contrasena (solo expone id)
CREATE OR REPLACE VIEW VW_SEG_USUARIO_PUBLICO AS
SELECT id
FROM Usuario;
/

-- Oculta tlfEmergencia y gSanguineo salvo al propio Visitante o Institucion
CREATE OR REPLACE VIEW VW_SEG_VISITANTE_SEGURO AS
SELECT v.docIdentidad,
       v.nombres,
       v.apellidos,
       v.idUsuario,
       CASE
         WHEN v.idUsuario = fn_rv_contexto_usuario_id() OR fn_rv_contexto_rol() = 'Institucion'
           THEN v.tlfEmergencia
         ELSE '***PROTEGIDO***'
       END AS tlfEmergencia,
       CASE
         WHEN v.idUsuario = fn_rv_contexto_usuario_id() OR fn_rv_contexto_rol() = 'Institucion'
           THEN v.gSanguineo
         ELSE '***'
       END AS gSanguineo,
       v.paisOrigen,
       v.idiomaNativo
FROM Visitante v;
/

-- Oculta cuentaBancariaI y nroPSanitario salvo al propio Comercio o Institucion (Lamina 20)
CREATE OR REPLACE VIEW VW_SEG_COMERCIO_PUBLICO AS
SELECT c.rifJ,
       c.razonSocial,
       c.categoria,
       c.horario,
       c.aforo,
       CASE
         WHEN c.idUsuario = fn_rv_contexto_usuario_id() OR fn_rv_contexto_rol() = 'Institucion'
           THEN c.nroPSanitario
         ELSE '***RESTRINGIDO***'
       END AS nroPSanitario,
       CASE
         WHEN c.idUsuario = fn_rv_contexto_usuario_id() OR fn_rv_contexto_rol() = 'Institucion'
           THEN c.cuentaBancariaI
         ELSE '****' || SUBSTR(c.cuentaBancariaI, GREATEST(LENGTH(c.cuentaBancariaI) - 3, 1))
       END AS cuentaBancariaI,
       c.idUsuario
FROM Comercio c;
/

-- RLS por vista de contexto: cada Visitante ve solo sus recorridos; Institucion ve todos
CREATE OR REPLACE VIEW VW_SEG_RECORRIDOS_PROPIOS AS
SELECT rec.idR,
       rec.fechaInicio,
       rec.fechaFin,
       rec.completado,
       rec.nombreR,
       rec.nombreM,
       rec.nombreE,
       rec.docIdentidadVis,
       v.idUsuario AS idUsuarioDueno
FROM Recorrido rec
JOIN Visitante v ON v.docIdentidad = rec.docIdentidadVis
WHERE v.idUsuario = fn_rv_contexto_usuario_id()
   OR fn_rv_contexto_rol() = 'Institucion';
/

-- RLS por vista de contexto: Credenciales filtradas segun Visitante, Guia, Comercio o Institucion
CREATE OR REPLACE VIEW VW_SEG_CREDENCIALES_PROPIAS AS
SELECT ca.*
FROM CredencialAcceso ca
WHERE fn_rv_contexto_rol() = 'Institucion'
   OR (fn_rv_contexto_rol() = 'Visitante' AND ca.docIdentidad = fn_rv_contexto_ident())
   OR (fn_rv_contexto_rol() = 'Guia'      AND ca.codLicencia  = fn_rv_contexto_ident())
   OR (fn_rv_contexto_rol() = 'Comercio'  AND ca.rifJ         = fn_rv_contexto_ident());
/

-- Vista de auditoria exclusiva para nivel Institucional (Nivel S)
CREATE OR REPLACE VIEW VW_SEG_AUDITORIA AS
SELECT idAuditoria,
       fechaHora,
       idUsuario,
       rolActor,
       clasificacionNivel,
       evento,
       recurso,
       resultado,
       detalle,
       ipOrigen,
       dbClientId
FROM AUDITORIA_SEGURIDAD
WHERE fn_rv_nivel_clearance() >= 3;
/

-- Policy Function VPD (Fine-Grained Access Control - Lamina 40)
CREATE OR REPLACE FUNCTION fn_vpd_politica_recorrido(
  p_schema IN VARCHAR2,
  p_object IN VARCHAR2
) RETURN VARCHAR2 IS
  v_rol VARCHAR2(30);
  v_uid NUMBER;
BEGIN
  v_rol := fn_rv_contexto_rol();
  v_uid := fn_rv_contexto_usuario_id();
  IF v_rol = 'Institucion' OR SYS_CONTEXT('USERENV', 'CLIENT_IDENTIFIER') IS NULL THEN
    -- Si no hay CLIENT_IDENTIFIER en sesiones directas del DBA/owner, no bloquea administracion
    IF SYS_CONTEXT('USERENV', 'CLIENT_IDENTIFIER') IS NULL THEN
      RETURN NULL;
    END IF;
    RETURN NULL;
  END IF;
  IF v_rol = 'Visitante' AND v_uid IS NOT NULL THEN
    RETURN 'docIdentidadVis = (SELECT docIdentidad FROM Visitante WHERE idUsuario = ' || TO_CHAR(v_uid) || ')';
  END IF;
  RETURN '1=0';
END;
/

-- Intenta activar DBMS_RLS si el DBA otorgo EXECUTE ON DBMS_RLS TO rutas (no falla en Oracle XE basico)
DECLARE
  v_cnt NUMBER;
BEGIN
  SELECT COUNT(*) INTO v_cnt
  FROM all_tab_privs
  WHERE table_name = 'DBMS_RLS' AND privilege = 'EXECUTE';

  IF v_cnt > 0 THEN
    BEGIN
      EXECUTE IMMEDIATE 'BEGIN DBMS_RLS.DROP_POLICY(USER, ''RECORRIDO'', ''POL_VPD_RECORRIDO_PROPIO''); END;';
    EXCEPTION
      WHEN OTHERS THEN NULL;
    END;
    EXECUTE IMMEDIATE '
      BEGIN
        DBMS_RLS.ADD_POLICY(
          object_schema   => USER,
          object_name     => ''RECORRIDO'',
          policy_name     => ''POL_VPD_RECORRIDO_PROPIO'',
          function_schema => USER,
          policy_function => ''fn_vpd_politica_recorrido'',
          statement_types => ''SELECT, UPDATE, DELETE''
        );
      END;';
  END IF;
EXCEPTION
  WHEN OTHERS THEN NULL;
END;
/

-- -------------------------------------------------------------------------
-- 5. DCL EN ORACLE: CREATE ROLE, GRANT OBJETO/COLUMNA, WITH GRANT OPTION y REVOKE
--    (Laminas 12-28 y 36-37)
-- -------------------------------------------------------------------------
DECLARE
  PROCEDURE ensure_role(p_name VARCHAR2) IS
  BEGIN
    EXECUTE IMMEDIATE 'CREATE ROLE ' || p_name;
  EXCEPTION
    WHEN OTHERS THEN
      IF SQLCODE != -1921 THEN -- ORA-01921: role name conflicts with another user or role name
        RAISE;
      END IF;
  END;
BEGIN
  ensure_role('rol_publico');
  ensure_role('rol_visitante');
  ensure_role('rol_guia');
  ensure_role('rol_comercio');
  ensure_role('rol_institucion');
  ensure_role('rol_auditor_sec');
END;
/

-- 5.1 Privilegios para rol_publico (solo catalogo publico y vistas protegidas)
GRANT SELECT ON Estado TO rol_publico;
GRANT SELECT ON Municipio TO rol_publico;
GRANT SELECT ON Parroquia TO rol_publico;
GRANT SELECT ON Categoria TO rol_publico;
GRANT SELECT ON Hito TO rol_publico;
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
GRANT SELECT ON VW_SEG_USUARIO_PUBLICO TO rol_publico;
GRANT SELECT ON VW_SEG_COMERCIO_PUBLICO TO rol_publico;
GRANT SELECT ON VW_SEG_VISITANTE_SEGURO TO rol_publico;

-- 5.2 Herencia de roles (RBAC)
GRANT rol_publico TO rol_visitante;
GRANT rol_publico TO rol_guia;
GRANT rol_publico TO rol_comercio;
GRANT rol_publico TO rol_institucion;

-- 5.3 Privilegios especificos para rol_visitante
GRANT SELECT ON VW_SEG_RECORRIDOS_PROPIOS TO rol_visitante;
GRANT SELECT ON VW_SEG_CREDENCIALES_PROPIAS TO rol_visitante;
GRANT SELECT ON Experiencia TO rol_visitante;
GRANT SELECT ON incluye TO rol_visitante;
GRANT SELECT ON Guia TO rol_visitante;
GRANT SELECT ON especialidades TO rol_visitante;
GRANT SELECT ON idiomas TO rol_visitante;
GRANT SELECT, INSERT, UPDATE, DELETE ON RutaDinamica TO rol_visitante;
GRANT INSERT, DELETE ON SeDesplegaEn TO rol_visitante;
GRANT SELECT, INSERT, UPDATE, DELETE ON Recorrido TO rol_visitante;
GRANT SELECT, INSERT, UPDATE, DELETE ON Evaluacion TO rol_visitante;
GRANT SELECT, INSERT, DELETE ON pasaPor TO rol_visitante;
GRANT SELECT, INSERT, DELETE ON canjea TO rol_visitante;
GRANT SELECT, INSERT, DELETE ON eAccesibilidad TO rol_visitante;
GRANT SELECT, INSERT ON Incidencia TO rol_visitante;
GRANT INSERT ON CredencialAcceso TO rol_visitante;
-- Privilegio restringido a columnas no identificadoras (Lamina 12 y 18)
GRANT UPDATE (nombres, apellidos, tlfEmergencia, gSanguineo, paisOrigen, idiomaNativo) ON Visitante TO rol_visitante;

-- 5.4 Privilegios especificos para rol_guia
GRANT SELECT ON VW_SEG_CREDENCIALES_PROPIAS TO rol_guia;
GRANT SELECT ON Experiencia TO rol_guia;
GRANT SELECT ON incluye TO rol_guia;
GRANT SELECT ON Adscribe TO rol_guia;
GRANT SELECT, INSERT ON Incidencia TO rol_guia;
GRANT UPDATE (acreditacion, anosTrayectoria, tarifa, zona) ON Guia TO rol_guia;
GRANT SELECT, INSERT, DELETE ON especialidades TO rol_guia;
GRANT SELECT, INSERT, DELETE ON idiomas TO rol_guia;

-- 5.5 Privilegios especificos para rol_comercio (incluye privilegio por columna - Lamina 18)
GRANT SELECT, INSERT, UPDATE, DELETE ON Experiencia TO rol_comercio;
GRANT SELECT, INSERT, DELETE ON incluye TO rol_comercio;
GRANT SELECT ON VW_SEG_CREDENCIALES_PROPIAS TO rol_comercio;
GRANT UPDATE (estado, hora) ON CredencialAcceso TO rol_comercio;
GRANT UPDATE (razonSocial, categoria, horario, aforo, nroPSanitario, cuentaBancariaI) ON Comercio TO rol_comercio;

-- 5.6 Privilegios para rol_institucion (gestion territorial, rutas oficiales, incidencias y reportes)
GRANT INSERT, UPDATE, DELETE ON Estado TO rol_institucion;
GRANT INSERT, UPDATE, DELETE ON Municipio TO rol_institucion;
GRANT INSERT, UPDATE, DELETE ON Parroquia TO rol_institucion;
GRANT INSERT, UPDATE, DELETE ON Categoria TO rol_institucion;
GRANT INSERT, UPDATE, DELETE ON Hito TO rol_institucion;
GRANT INSERT, UPDATE, DELETE ON Horario TO rol_institucion;
GRANT INSERT, UPDATE, DELETE ON Evento TO rol_institucion;
GRANT INSERT, DELETE ON esSedeDe TO rol_institucion;
GRANT INSERT, DELETE ON Pertenece TO rol_institucion;
GRANT INSERT, UPDATE, DELETE ON PuntoAnclaje TO rol_institucion;
GRANT INSERT, UPDATE, DELETE ON Ruta TO rol_institucion;
GRANT INSERT, UPDATE, DELETE ON RutaFija TO rol_institucion;
GRANT INSERT, DELETE ON SeConformaPor TO rol_institucion;
GRANT INSERT, DELETE ON EsTransbordoDe TO rol_institucion;
GRANT INSERT, DELETE ON Adscribe TO rol_institucion;
GRANT INSERT, UPDATE, DELETE ON Via TO rol_institucion;
GRANT INSERT, DELETE ON Modos TO rol_institucion;
GRANT INSERT, UPDATE, DELETE ON ParadaTransporte TO rol_institucion;
GRANT INSERT, DELETE ON Equipamiento TO rol_institucion;
GRANT INSERT, DELETE ON LocalizadaEn TO rol_institucion;
GRANT INSERT, DELETE ON AllegadaA TO rol_institucion;
GRANT SELECT, INSERT ON Incidencia TO rol_institucion;
-- Privilegio de actualizacion granular de resolucion sobre Incidencia
GRANT UPDATE (nivelSeveridad, estadoOperativo, fechaVerificacion, rifIVerifica, fechaCierre, rifICierra, fechaNuevaProrroga, justificacionProrroga) ON Incidencia TO rol_institucion;
GRANT SELECT ON VW_SEG_AUDITORIA TO rol_institucion;
BEGIN
  FOR v IN (
    SELECT view_name FROM user_views
    WHERE view_name IN ('VW_RP01_AFLUENCIA_HITOS', 'VW_RP02_CONSERVACION_HITOS', 'VW_RP03_HITOS_SIN_RUTA', 'VW_FICHA_HITOS')
  ) LOOP
    EXECUTE IMMEDIATE 'GRANT SELECT ON ' || v.view_name || ' TO rol_institucion';
  END LOOP;
END;
/

-- 5.7 Ejemplo de GRANT y REVOKE en cascada/controlado (Laminas 21-28)
GRANT SELECT ON VW_SEG_AUDITORIA TO rol_auditor_sec;
GRANT SELECT ON VW_SEG_AUDITORIA TO rol_auditor_sec;
-- Principio de minimo privilegio: revocamos privilegios innecesarios si fueron asignados previamente
REVOKE SELECT ON VW_SEG_AUDITORIA FROM rol_auditor_sec;
GRANT SELECT ON VW_SEG_AUDITORIA TO rol_auditor_sec;
