-- =========================================================================
-- RutasVenezuela - MODULO 3: Actores, Experiencia, Credencial y Evaluación
-- Responsable: Marcello Fasano
-- Script 3: PROCEDIMIENTOS
-- =========================================================================

-- 3.1 RF-29: Crear la cuenta de acceso y devolver el id generado
CREATE OR REPLACE PROCEDURE crear_usuario (
    p_contrasena IN  VARCHAR2,
    p_idUsuario  OUT NUMBER
)
IS
BEGIN
    INSERT INTO Usuario (contrasena)
    VALUES (p_contrasena)
    RETURNING id INTO p_idUsuario;
END crear_usuario;
/

-- 3.2 RF-25: Registrar visitante (crea primero su Usuario y luego el Visitante)
CREATE OR REPLACE PROCEDURE registrar_visitante (
    p_docIdentidad  IN VARCHAR2,
    p_nombres       IN VARCHAR2,
    p_apellidos     IN VARCHAR2,
    p_tlfEmergencia IN VARCHAR2,
    p_gSanguineo    IN VARCHAR2,
    p_paisOrigen    IN VARCHAR2,
    p_idiomaNativo  IN VARCHAR2,
    p_contrasena    IN VARCHAR2
)
IS
    v_idUsuario Usuario.id%TYPE;
BEGIN
    -- Primero creo el Usuario, porque Visitante.idUsuario es una FK obligatoria
    crear_usuario(p_contrasena, v_idUsuario);

    INSERT INTO Visitante (docIdentidad, nombres, apellidos, tlfEmergencia,
                           gSanguineo, paisOrigen, idiomaNativo, idUsuario)
    VALUES (p_docIdentidad, p_nombres, p_apellidos, p_tlfEmergencia,
            p_gSanguineo, p_paisOrigen, p_idiomaNativo, v_idUsuario);
END registrar_visitante;
/


-- Agregar el att multival accesibilidad (se llama una vez por valor)
CREATE OR REPLACE PROCEDURE agregar_accesibilidad (
    p_docIdentidad IN VARCHAR2,
    p_valor        IN VARCHAR2
)
IS
BEGIN
    INSERT INTO eAccesibilidad (docIdentidad, valor)
    VALUES (p_docIdentidad, p_valor);
END agregar_accesibilidad;
/

-- 3.3 RF-26: Registrar guía (crea primero su Usuario y luego el Guia)
CREATE OR REPLACE PROCEDURE registrar_guia (
    p_codLicencia  IN VARCHAR2,
    p_nroRegistro  IN VARCHAR2,
    p_acreditacion IN VARCHAR2,
    p_anosTrayectoria IN NUMBER,
    p_tarifa       IN NUMBER,
    p_zona         IN VARCHAR2,
    p_contrasena   IN VARCHAR2
)
IS
    v_idUsuario Usuario.id%TYPE;
BEGIN
    -- Primero creo el Usuario, porque Guia.idUsuario es una FK obligatoria
    crear_usuario(p_contrasena, v_idUsuario);
    
    INSERT INTO Guia (codLicencia, nroRegistro, acreditacion, anosTrayectoria,
                      tarifa, zona, idUsuario)
    VALUES (p_codLicencia, p_nroRegistro, p_acreditacion, p_anosTrayectoria,
            p_tarifa, p_zona, v_idUsuario);
END registrar_guia;
/

CREATE OR REPLACE PROCEDURE agregar_especialidad (
    p_codLicencia IN VARCHAR2,
    p_nroRegistro IN VARCHAR2,
    p_valor       IN VARCHAR2
)
IS
BEGIN
    INSERT INTO especialidades (codLicencia, nroRegistro, valor)
    VALUES (p_codLicencia, p_nroRegistro, p_valor);
END agregar_especialidad;
/

CREATE OR REPLACE PROCEDURE agregar_idioma (
    p_codLicencia IN VARCHAR2,
    p_nroRegistro IN VARCHAR2,
    p_valor       IN VARCHAR2
)
IS
BEGIN
    INSERT INTO idiomas (codLicencia, nroRegistro, valor)
    VALUES (p_codLicencia, p_nroRegistro, p_valor);
END agregar_idioma;
/

-- 3.4 RF-27: Registrar comercio (crea primero su Usuario y luego el Comercio)
CREATE OR REPLACE PROCEDURE registrar_comercio (
    p_rifJ            IN VARCHAR2,
    p_razonSocial     IN VARCHAR2,
    p_categoria       IN VARCHAR2,
    p_horario         IN VARCHAR2,
    p_aforo           IN NUMBER,
    p_nroPSanitario   IN VARCHAR2,
    p_cuentaBancaria  IN VARCHAR2,
    p_contrasena      IN VARCHAR2
)
IS
    v_idUsuario Usuario.id%TYPE;
BEGIN
    -- Primero creo el Usuario, porque Comercio.idUsuario es una FK obligatoria
    crear_usuario(p_contrasena, v_idUsuario);
    
    INSERT INTO Comercio (rifJ, razonSocial, categoria, horario, aforo,
                          nroPSanitario, cuentaBancariaI, idUsuario)
    VALUES (p_rifJ, p_razonSocial, p_categoria, p_horario, p_aforo,
            p_nroPSanitario, p_cuentaBancaria, v_idUsuario);
END registrar_comercio;
/

-- 3.5 RF-28: Registrar instituciones 
CREATE OR REPLACE PROCEDURE registrar_institucion (
    p_rifI              IN VARCHAR2,
    p_denomOf           IN VARCHAR2,
    p_nivelTerritorial  IN VARCHAR2,
    p_decretoAP         IN VARCHAR2,
    p_contrasena        IN VARCHAR2,
    p_nomFuncionario    IN VARCHAR2
)
IS
    v_idUsuario Usuario.id%TYPE;
BEGIN
    -- Primero creo el Usuario, porque Institucion.idUsuario es una FK obligatoria
    crear_usuario(p_contrasena, v_idUsuario);
    
    INSERT INTO Institucion (rifI, denomOf, nivelTerritorial, decretoAP, idUsuario, nomFuncionario)
    VALUES (p_rifI, p_denomOf, p_nivelTerritorial, p_decretoAP, v_idUsuario, p_nomFuncionario);
END registrar_institucion;
/

-- 3.6 RF-30: Crear una experiencia promocional 
CREATE OR REPLACE PROCEDURE crear_experiencia (
    p_titulo               IN VARCHAR2,
    p_fechaActivacion      IN DATE,
    p_descripcion          IN VARCHAR2,
    p_fechaVencimiento     IN DATE,
    p_precioTotal          IN NUMBER,
    p_descuento            IN NUMBER,
    p_cupoMaxParticipantes IN NUMBER,
    p_codPromocional       IN VARCHAR2,
    p_codLicencia          IN VARCHAR2,
    p_nroRegistro          IN VARCHAR2,
    p_rifJ                 IN VARCHAR2,
    p_nombreR              IN VARCHAR2,
    p_nombreM              IN VARCHAR2,
    p_nombreE              IN VARCHAR2
)
IS
BEGIN
    INSERT INTO Experiencia (titulo, fechaActivacion, descripcion, fechaVencimiento,
                             precioTotal, descuento, cupoMaxParticipantes, codPromocional,
                             codLicencia, nroRegistro, rifJ, nombreR, nombreM, nombreE)
    VALUES (p_titulo, p_fechaActivacion, p_descripcion, p_fechaVencimiento,
            p_precioTotal, p_descuento, p_cupoMaxParticipantes, p_codPromocional,
            p_codLicencia, p_nroRegistro, p_rifJ, p_nombreR, p_nombreM, p_nombreE);
END crear_experiencia;
/

-- 3.7 RF-31: Emitir credencial
CREATE OR REPLACE PROCEDURE emitir_credencial (
    p_codCredencial     IN VARCHAR2,
    p_fecha             IN DATE,
    p_hora              IN VARCHAR2,
    p_monto             IN NUMBER,
    p_cantBeneficiarios IN NUMBER,
    p_docIdentidad      IN VARCHAR2,
    p_codLicencia       IN VARCHAR2 DEFAULT NULL,
    p_nroRegistro       IN VARCHAR2 DEFAULT NULL,
    p_rifJ              IN VARCHAR2 DEFAULT NULL,
    p_nombreH           IN VARCHAR2 DEFAULT NULL,
    p_nombreP           IN VARCHAR2 DEFAULT NULL,
    p_nombreMH          IN VARCHAR2 DEFAULT NULL,
    p_nombreEH          IN VARCHAR2 DEFAULT NULL
)
IS
BEGIN
    -- El RF-31 pide un validador: un guía o un comercio aliado
    IF p_codLicencia IS NULL AND p_rifJ IS NULL THEN
        RAISE_APPLICATION_ERROR(-20001,
            'La credencial necesita un guía o un comercio validador');
    END IF;

    INSERT INTO CredencialAcceso (codCredencial, fecha, hora, monto, estado,
                                  cantBeneficiarios, docIdentidad,
                                  codLicencia, nroRegistro, rifJ,
                                  nombreH, nombreP, nombreMH, nombreEH)
    VALUES (p_codCredencial, p_fecha, p_hora, p_monto, 'emitido',
            p_cantBeneficiarios, p_docIdentidad,
            p_codLicencia, p_nroRegistro, p_rifJ,
            p_nombreH, p_nombreP, p_nombreMH, p_nombreEH);
END emitir_credencial;
/

-- 3.8 RF-32: Registrar evaluación
CREATE OR REPLACE PROCEDURE registrar_evaluacion (
    p_calificacion    IN  NUMBER,
    p_indiceSeguridad IN  NUMBER,
    p_comentario      IN  VARCHAR2,
    p_docIdentidad    IN  VARCHAR2,
    p_codResena       OUT NUMBER,
    p_nombreR         IN  VARCHAR2 DEFAULT NULL,
    p_nombreM         IN  VARCHAR2 DEFAULT NULL,
    p_nombreE         IN  VARCHAR2 DEFAULT NULL,
    p_nombreH         IN  VARCHAR2 DEFAULT NULL,
    p_nombreP         IN  VARCHAR2 DEFAULT NULL,
    p_nombreMH        IN  VARCHAR2 DEFAULT NULL,
    p_nombreEH        IN  VARCHAR2 DEFAULT NULL
)
IS
    v_cuenta NUMBER;
BEGIN
    -- Debe evaluarse una ruta, un hito, o ambos
    IF (p_nombreR IS NULL AND p_nombreH IS NULL) OR
       (p_nombreR IS NOT NULL AND p_nombreH IS NOT NULL) THEN
        RAISE_APPLICATION_ERROR(-20002,
            'Debe indicar la ruta o el hito que se evalúa');
    END IF;

    -- Si evalúa una ruta: el visitante debe haber completado el recorrido
    IF p_nombreR IS NOT NULL THEN
        SELECT COUNT(*) INTO v_cuenta
        FROM Recorrido
        WHERE docIdentidadVis = p_docIdentidad
          AND nombreR = p_nombreR
          AND nombreM = p_nombreM
          AND nombreE = p_nombreE
          AND completado = 'S';

        IF v_cuenta = 0 THEN
            RAISE_APPLICATION_ERROR(-20003,
                'El visitante no ha completado el recorrido de esta ruta');
        END IF;
    END IF;

    -- Si evalúa un hito: el visitante debe haber pasado por él
    IF p_nombreH IS NOT NULL THEN
        SELECT COUNT(*) INTO v_cuenta
        FROM pasaPor
        WHERE docIdentidad = p_docIdentidad
          AND nombreH  = p_nombreH
          AND nombreP  = p_nombreP
          AND nombreMH = p_nombreMH
          AND nombreEH = p_nombreEH;

        IF v_cuenta = 0 THEN
            RAISE_APPLICATION_ERROR(-20004,
                'El visitante no ha visitado este hito');
        END IF;
    END IF;

    -- Si llegó aquí, la validación pasó: verificacion = 1
    INSERT INTO Evaluacion (calificacion, indiceSeguridad, fechaEmision,
                            comentario, verificacion, docIdentidad,
                            nombreR, nombreM, nombreE,
                            nombreH, nombreP, nombreMH, nombreEH)
    VALUES (p_calificacion, p_indiceSeguridad, SYSDATE,
            p_comentario, 1, p_docIdentidad,
            p_nombreR, p_nombreM, p_nombreE,
            p_nombreH, p_nombreP, p_nombreMH, p_nombreEH)
    RETURNING codResena INTO p_codResena;
END registrar_evaluacion;
/

-- RF-33: Consultar perfil de visitante, guía, comercio o institución
CREATE OR REPLACE PROCEDURE consultar_perfil_visitante (
    p_docIdentidad IN VARCHAR2, p_resultado OUT SYS_REFCURSOR
) IS
BEGIN
    OPEN p_resultado FOR
        SELECT v.docIdentidad, v.nombres, v.apellidos, v.tlfEmergencia,
               v.gSanguineo, v.paisOrigen, v.idiomaNativo,
               (SELECT LISTAGG(a.valor, ', ') WITHIN GROUP (ORDER BY a.valor)
                  FROM eAccesibilidad a WHERE a.docIdentidad = v.docIdentidad) AS accesibilidad
          FROM Visitante v WHERE v.docIdentidad = p_docIdentidad;
END;
/

CREATE OR REPLACE PROCEDURE consultar_perfil_guia (
    p_codLicencia IN VARCHAR2, p_nroRegistro IN VARCHAR2, p_resultado OUT SYS_REFCURSOR
) IS
BEGIN
    OPEN p_resultado FOR
        SELECT g.codLicencia, g.nroRegistro, g.acreditacion, g.anosTrayectoria, g.tarifa, g.zona,
               (SELECT LISTAGG(e.valor, ', ') WITHIN GROUP (ORDER BY e.valor)
                  FROM especialidades e WHERE e.codLicencia = g.codLicencia AND e.nroRegistro = g.nroRegistro) AS especialidades,
               (SELECT LISTAGG(i.valor, ', ') WITHIN GROUP (ORDER BY i.valor)
                  FROM idiomas i WHERE i.codLicencia = g.codLicencia AND i.nroRegistro = g.nroRegistro) AS idiomas
          FROM Guia g WHERE g.codLicencia = p_codLicencia AND g.nroRegistro = p_nroRegistro;
END;
/

CREATE OR REPLACE PROCEDURE consultar_perfil_comercio (
    p_rifJ IN VARCHAR2, p_resultado OUT SYS_REFCURSOR
) IS
BEGIN
    OPEN p_resultado FOR
        SELECT rifJ, razonSocial, categoria, horario, aforo, nroPSanitario, cuentaBancariaI
          FROM Comercio WHERE rifJ = p_rifJ;
END;
/

CREATE OR REPLACE PROCEDURE consultar_perfil_institucion (
    p_rifI IN VARCHAR2, p_resultado OUT SYS_REFCURSOR
) IS
BEGIN
    OPEN p_resultado FOR
        SELECT rifI, denomOf, nivelTerritorial, nomFuncionario, decretoAP
          FROM Institucion WHERE rifI = p_rifI;
END;
/

CREATE OR REPLACE PROCEDURE buscar_guias (
    p_zona IN VARCHAR2 DEFAULT NULL, p_idioma IN VARCHAR2 DEFAULT NULL,
    p_especialidad IN VARCHAR2 DEFAULT NULL, p_resultado OUT SYS_REFCURSOR
) IS
BEGIN
    OPEN p_resultado FOR
        SELECT g.codLicencia, g.nroRegistro, g.zona, g.tarifa, g.anosTrayectoria
          FROM Guia g
         WHERE (p_zona IS NULL OR g.zona = p_zona)
           AND (p_idioma IS NULL OR EXISTS (
               SELECT 1 FROM idiomas i WHERE i.codLicencia = g.codLicencia AND i.nroRegistro = g.nroRegistro AND i.valor = p_idioma))
           AND (p_especialidad IS NULL OR EXISTS (
               SELECT 1 FROM especialidades e WHERE e.codLicencia = g.codLicencia AND e.nroRegistro = g.nroRegistro AND e.valor = p_especialidad))
         ORDER BY g.tarifa;
END;
/

CREATE OR REPLACE PROCEDURE historial_visitante (
    p_docIdentidad IN VARCHAR2, p_resultado OUT SYS_REFCURSOR
) IS
BEGIN
    OPEN p_resultado FOR
        SELECT 'Credencial' AS tipo, fecha, codCredencial AS detalle FROM CredencialAcceso WHERE docIdentidad = p_docIdentidad
        UNION ALL
        SELECT 'Canje', fechaActivacion, titulo FROM canjea WHERE docIdentidad = p_docIdentidad
        UNION ALL
        SELECT 'Evaluacion', fechaEmision, TO_CHAR(codResena) FROM Evaluacion WHERE docIdentidad = p_docIdentidad
         ORDER BY 2 DESC;
END;
/

-- RF-34: Consultar valoraciones y evaluaciones recibidas de una ruta o hito
CREATE OR REPLACE PROCEDURE consultar_evaluaciones (
    p_nombreR  IN VARCHAR2 DEFAULT NULL, p_nombreM  IN VARCHAR2 DEFAULT NULL, p_nombreE  IN VARCHAR2 DEFAULT NULL,
    p_nombreH  IN VARCHAR2 DEFAULT NULL, p_nombreP  IN VARCHAR2 DEFAULT NULL, p_nombreMH IN VARCHAR2 DEFAULT NULL, p_nombreEH IN VARCHAR2 DEFAULT NULL,
    p_resumen OUT SYS_REFCURSOR, p_detalle OUT SYS_REFCURSOR
) IS
BEGIN
    OPEN p_resumen FOR
        SELECT COUNT(*) AS total,
               ROUND(AVG(calificacion), 2) AS promedioCalificacion,
               ROUND(AVG(indiceSeguridad), 2) AS promedioSeguridad
          FROM Evaluacion
         WHERE (p_nombreR IS NOT NULL AND nombreR = p_nombreR AND nombreM = p_nombreM AND nombreE = p_nombreE)
            OR (p_nombreH IS NOT NULL AND nombreH = p_nombreH AND nombreP = p_nombreP AND nombreMH = p_nombreMH AND nombreEH = p_nombreEH);
    OPEN p_detalle FOR
        SELECT codResena, calificacion, indiceSeguridad, comentario, fechaEmision
          FROM Evaluacion
         WHERE (p_nombreR IS NOT NULL AND nombreR = p_nombreR AND nombreM = p_nombreM AND nombreE = p_nombreE)
            OR (p_nombreH IS NOT NULL AND nombreH = p_nombreH AND nombreP = p_nombreP AND nombreMH = p_nombreMH AND nombreEH = p_nombreEH)
         ORDER BY fechaEmision DESC;
END;
/

-- RF-35: Validar credencial y listar experiencias vigentes de una ruta
CREATE OR REPLACE PROCEDURE validar_credencial (
    p_codCredencial IN VARCHAR2, p_autentica OUT NUMBER, p_estado OUT VARCHAR2
) IS
BEGIN
    SELECT estado INTO p_estado FROM CredencialAcceso WHERE codCredencial = p_codCredencial;
    p_autentica := 1;
EXCEPTION
    WHEN NO_DATA_FOUND THEN p_autentica := 0; p_estado := NULL;
END;
/

CREATE OR REPLACE PROCEDURE listar_experiencias_vigentes (
    p_nombreR IN VARCHAR2, p_nombreM IN VARCHAR2, p_nombreE IN VARCHAR2, p_resultado OUT SYS_REFCURSOR
) IS
BEGIN
    OPEN p_resultado FOR
        SELECT titulo, fechaActivacion, descripcion, fechaVencimiento, precioTotal, descuento, cupoMaxParticipantes, codPromocional
          FROM Experiencia
         WHERE nombreR = p_nombreR AND nombreM = p_nombreM AND nombreE = p_nombreE
           AND SYSDATE BETWEEN fechaActivacion AND fechaVencimiento
         ORDER BY fechaVencimiento;
END;
/

-- RF-36: Actualizar datos de actores y cambiar contraseña
CREATE OR REPLACE PROCEDURE actualizar_visitante (
    p_docIdentidad IN VARCHAR2, p_nombres IN VARCHAR2, p_apellidos IN VARCHAR2,
    p_tlfEmergencia IN VARCHAR2, p_gSanguineo IN VARCHAR2, p_paisOrigen IN VARCHAR2, p_idiomaNativo IN VARCHAR2
) IS
BEGIN
    UPDATE Visitante
       SET nombres = p_nombres, apellidos = p_apellidos, tlfEmergencia = p_tlfEmergencia,
           gSanguineo = p_gSanguineo, paisOrigen = p_paisOrigen, idiomaNativo = p_idiomaNativo
     WHERE docIdentidad = p_docIdentidad;
    IF SQL%ROWCOUNT = 0 THEN RAISE_APPLICATION_ERROR(-20010, 'No existe el visitante'); END IF;
END;
/

CREATE OR REPLACE PROCEDURE actualizar_guia (
    p_codLicencia IN VARCHAR2, p_nroRegistro IN VARCHAR2, p_acreditacion IN VARCHAR2,
    p_anosTrayectoria IN NUMBER, p_tarifa IN NUMBER, p_zona IN VARCHAR2
) IS
BEGIN
    UPDATE Guia
       SET acreditacion = p_acreditacion, anosTrayectoria = p_anosTrayectoria, tarifa = p_tarifa, zona = p_zona
     WHERE codLicencia = p_codLicencia AND nroRegistro = p_nroRegistro;
    IF SQL%ROWCOUNT = 0 THEN RAISE_APPLICATION_ERROR(-20011, 'No existe el guía'); END IF;
END;
/

CREATE OR REPLACE PROCEDURE actualizar_comercio (
    p_rifJ IN VARCHAR2, p_razonSocial IN VARCHAR2, p_categoria IN VARCHAR2, p_horario IN VARCHAR2,
    p_aforo IN NUMBER, p_nroPSanitario IN VARCHAR2, p_cuentaBancariaI IN VARCHAR2
) IS
BEGIN
    UPDATE Comercio
       SET razonSocial = p_razonSocial, categoria = p_categoria, horario = p_horario,
           aforo = p_aforo, nroPSanitario = p_nroPSanitario, cuentaBancariaI = p_cuentaBancariaI
     WHERE rifJ = p_rifJ;
    IF SQL%ROWCOUNT = 0 THEN RAISE_APPLICATION_ERROR(-20012, 'No existe el comercio'); END IF;
END;
/

CREATE OR REPLACE PROCEDURE actualizar_institucion (
    p_rifI IN VARCHAR2, p_denomOf IN VARCHAR2, p_nivelTerritorial IN VARCHAR2,
    p_nomFuncionario IN VARCHAR2, p_decretoAP IN VARCHAR2
) IS
BEGIN
    UPDATE Institucion
       SET denomOf = p_denomOf, nivelTerritorial = p_nivelTerritorial, nomFuncionario = p_nomFuncionario, decretoAP = p_decretoAP
     WHERE rifI = p_rifI;
    IF SQL%ROWCOUNT = 0 THEN RAISE_APPLICATION_ERROR(-20013, 'No existe la institución'); END IF;
END;
/

CREATE OR REPLACE PROCEDURE cambiar_contrasena (
    p_idUsuario IN NUMBER, p_contrasenaActual IN VARCHAR2, p_contrasenaNueva IN VARCHAR2
) IS
BEGIN
    UPDATE Usuario SET contrasena = p_contrasenaNueva WHERE id = p_idUsuario AND contrasena = p_contrasenaActual;
    IF SQL%ROWCOUNT = 0 THEN RAISE_APPLICATION_ERROR(-20014, 'Usuario o contraseña actual incorrectos'); END IF;
END;
/

-- RF-37: Editar o desactivar experiencia; canjear o cancelar una credencial
CREATE OR REPLACE PROCEDURE editar_experiencia (
    p_titulo IN VARCHAR2, p_fechaActivacion IN DATE, p_descripcion IN VARCHAR2, p_fechaVencimiento IN DATE,
    p_precioTotal IN NUMBER, p_descuento IN NUMBER, p_cupoMaxParticipantes IN NUMBER, p_codPromocional IN VARCHAR2
) IS
BEGIN
    UPDATE Experiencia
       SET descripcion = p_descripcion, fechaVencimiento = p_fechaVencimiento, precioTotal = p_precioTotal,
           descuento = p_descuento, cupoMaxParticipantes = p_cupoMaxParticipantes, codPromocional = p_codPromocional
     WHERE titulo = p_titulo AND fechaActivacion = p_fechaActivacion;
    IF SQL%ROWCOUNT = 0 THEN RAISE_APPLICATION_ERROR(-20015, 'No existe la experiencia'); END IF;
END;
/

CREATE OR REPLACE PROCEDURE desactivar_experiencia (
    p_titulo IN VARCHAR2, p_fechaActivacion IN DATE
) IS
BEGIN
    UPDATE Experiencia
       SET fechaVencimiento = GREATEST(fechaActivacion, SYSDATE - (1/86400))
     WHERE titulo = p_titulo AND fechaActivacion = p_fechaActivacion;
    IF SQL%ROWCOUNT = 0 THEN RAISE_APPLICATION_ERROR(-20015, 'No existe la experiencia'); END IF;
END;
/

CREATE OR REPLACE PROCEDURE canjear_credencial (p_codCredencial IN VARCHAR2) IS
    v_estado      CredencialAcceso.estado%TYPE;
    v_nombreH     CredencialAcceso.nombreH%TYPE;
    v_nombreP     CredencialAcceso.nombreP%TYPE;
    v_nombreMH    CredencialAcceso.nombreMH%TYPE;
    v_nombreEH    CredencialAcceso.nombreEH%TYPE;
    v_libreAcceso Hito.libreAcceso%TYPE;
    v_dia         VARCHAR2(15);
    v_cuenta      NUMBER;
BEGIN
    SELECT estado, nombreH, nombreP, nombreMH, nombreEH
      INTO v_estado, v_nombreH, v_nombreP, v_nombreMH, v_nombreEH
      FROM CredencialAcceso WHERE codCredencial = p_codCredencial FOR UPDATE;

    IF v_estado <> 'emitido' THEN
        RAISE_APPLICATION_ERROR(-20017, 'No se puede canjear en estado: ' || v_estado);
    END IF;

    IF v_nombreH IS NOT NULL THEN
        SELECT libreAcceso INTO v_libreAcceso
          FROM Hito WHERE nombreH = v_nombreH AND nombreP = v_nombreP AND nombreM = v_nombreMH AND nombreE = v_nombreEH;

        -- Solo exige horario si libreAcceso es falso (0)
        IF v_libreAcceso = 'N' THEN
            v_dia := CASE TO_CHAR(SYSDATE, 'DY', 'NLS_DATE_LANGUAGE=ENGLISH')
                         WHEN 'MON' THEN 'Lunes' WHEN 'TUE' THEN 'Martes' WHEN 'WED' THEN 'Miercoles'
                         WHEN 'THU' THEN 'Jueves' WHEN 'FRI' THEN 'Viernes' WHEN 'SAT' THEN 'Sabado' ELSE 'Domingo'
                     END;
            SELECT COUNT(*) INTO v_cuenta FROM Horario
             WHERE nombreH = v_nombreH AND nombreP = v_nombreP AND nombreM = v_nombreMH AND nombreE = v_nombreEH
               AND dia = v_dia AND TO_CHAR(SYSDATE, 'HH24:MI') BETWEEN horaApertura AND horaCierre;
            IF v_cuenta = 0 THEN RAISE_APPLICATION_ERROR(-20018, 'Fuera del horario autorizado del hito'); END IF;
        END IF;
    END IF;

    UPDATE CredencialAcceso SET estado = 'canjeado' WHERE codCredencial = p_codCredencial;
EXCEPTION
    WHEN NO_DATA_FOUND THEN RAISE_APPLICATION_ERROR(-20016, 'No existe la credencial');
END;
/

CREATE OR REPLACE PROCEDURE cancelar_credencial (p_codCredencial IN VARCHAR2) IS
BEGIN
    UPDATE CredencialAcceso SET estado = 'cancelado' WHERE codCredencial = p_codCredencial AND estado = 'emitido';
    IF SQL%ROWCOUNT = 0 THEN RAISE_APPLICATION_ERROR(-20019, 'Credencial inexistente o no está en estado emitido'); END IF;
END;
/

-- RF-38: Editar una evaluación propia
CREATE OR REPLACE PROCEDURE editar_evaluacion (
    p_codResena IN NUMBER, p_docIdentidad IN VARCHAR2,
    p_calificacion IN NUMBER, p_indiceSeguridad IN NUMBER, p_comentario IN VARCHAR2
) IS
BEGIN
    UPDATE Evaluacion
       SET calificacion = p_calificacion, indiceSeguridad = p_indiceSeguridad, comentario = p_comentario
     WHERE codResena = p_codResena AND docIdentidad = p_docIdentidad;
    IF SQL%ROWCOUNT = 0 THEN RAISE_APPLICATION_ERROR(-20021, 'Evaluación inexistente o no pertenece al visitante'); END IF;
END;
/

-- RF-39: Dar de baja un usuario y retirar experiencias vencidasS
/*
CREATE OR REPLACE PROCEDURE dar_baja_usuario (p_idUsuario IN NUMBER) IS
BEGIN
    DELETE FROM Usuario WHERE id = p_idUsuario;
    IF SQL%ROWCOUNT = 0 THEN RAISE_APPLICATION_ERROR(-20030, 'No existe el usuario'); END IF;
END;
/
*/

CREATE OR REPLACE PROCEDURE retirar_experiencias_vencidas (p_retiradas OUT NUMBER) IS
BEGIN
    DELETE FROM Experiencia WHERE fechaVencimiento < SYSDATE;
    p_retiradas := SQL%ROWCOUNT;
END;
/

CREATE OR REPLACE PROCEDURE eliminar_evaluacion (p_codResena IN NUMBER) IS
BEGIN
    DELETE FROM Evaluacion WHERE codResena = p_codResena;
    IF SQL%ROWCOUNT = 0 THEN RAISE_APPLICATION_ERROR(-20034, 'No existe la evaluación'); END IF;
END;
/



