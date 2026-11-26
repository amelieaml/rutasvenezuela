-- =====================================================================
-- RutasVenezuela - MODULO 2: Rutas, Vias, Paradas e Incidencias
-- Responsable: Amelie Moreno
-- Script 3: PROCEDIMIENTOS
-- =====================================================================

-- 3.1. RF-11: Crear Ruta Fija con 2 hitos iniciales y 1 via
CREATE OR REPLACE PROCEDURE sp_crear_ruta_fija (
    p_nombreR         IN VARCHAR2,
    p_nombreM         IN VARCHAR2,
    p_nombreE         IN VARCHAR2,
    p_duracion        IN NUMBER,
    p_mejorHoraInicio IN VARCHAR2,
    p_nivelDificultad IN VARCHAR2,
    p_idV             IN NUMBER,
    p_hito1           IN VARCHAR2,
    p_parroquia1      IN VARCHAR2,
    p_hito2           IN VARCHAR2,
    p_parroquia2      IN VARCHAR2
)
IS
BEGIN
    INSERT INTO Ruta (nombreR, nombreM, nombreE, duracion, mejorHoraInicio, nivelDificultad)
    VALUES (p_nombreR, p_nombreM, p_nombreE, p_duracion, p_mejorHoraInicio, p_nivelDificultad);

    INSERT INTO RutaFija (nombreR, nombreM, nombreE)
    VALUES (p_nombreR, p_nombreM, p_nombreE);

    INSERT INTO SeDesplegaEn (nombreR, nombreM, nombreE, idV)
    VALUES (p_nombreR, p_nombreM, p_nombreE, p_idV);

    INSERT INTO SeConformaPor (nombreR, nombreM, nombreE, nombreH, nombreP, nombreMH, nombreEH, orden)
    VALUES (p_nombreR, p_nombreM, p_nombreE, p_hito1, p_parroquia1, p_nombreM, p_nombreE, 1);

    INSERT INTO SeConformaPor (nombreR, nombreM, nombreE, nombreH, nombreP, nombreMH, nombreEH, orden)
    VALUES (p_nombreR, p_nombreM, p_nombreE, p_hito2, p_parroquia2, p_nombreM, p_nombreE, 2);
END;
/

-- 3.2. RF-12: Crear Ruta Dinamica personalizada con preferencias de transporte
CREATE OR REPLACE PROCEDURE sp_crear_ruta_dinamica (
    p_nombreR         IN VARCHAR2,
    p_nombreM         IN VARCHAR2,
    p_nombreE         IN VARCHAR2,
    p_docIdentidadVis IN VARCHAR2,
    p_duracion        IN NUMBER,
    p_mejorHoraInicio IN VARCHAR2,
    p_nivelDificultad IN VARCHAR2,
    p_prefTransporte  IN VARCHAR2,
    p_idV             IN NUMBER,
    p_hito1           IN VARCHAR2,
    p_parroquia1      IN VARCHAR2,
    p_hito2           IN VARCHAR2,
    p_parroquia2      IN VARCHAR2
)
IS
BEGIN
    INSERT INTO Ruta (nombreR, nombreM, nombreE, duracion, mejorHoraInicio, nivelDificultad)
    VALUES (p_nombreR, p_nombreM, p_nombreE, p_duracion, p_mejorHoraInicio, p_nivelDificultad);

    INSERT INTO RutaDinamica (nombreR, nombreM, nombreE, docIdentidadVis)
    VALUES (p_nombreR, p_nombreM, p_nombreE, p_docIdentidadVis);

    IF p_prefTransporte IS NOT NULL THEN
        INSERT INTO PrefTransporte (nombreR, nombreM, nombreE, valor)
        VALUES (p_nombreR, p_nombreM, p_nombreE, p_prefTransporte);
    END IF;

    INSERT INTO SeDesplegaEn (nombreR, nombreM, nombreE, idV)
    VALUES (p_nombreR, p_nombreM, p_nombreE, p_idV);

    INSERT INTO SeConformaPor (nombreR, nombreM, nombreE, nombreH, nombreP, nombreMH, nombreEH, orden)
    VALUES (p_nombreR, p_nombreM, p_nombreE, p_hito1, p_parroquia1, p_nombreM, p_nombreE, 1);

    INSERT INTO SeConformaPor (nombreR, nombreM, nombreE, nombreH, nombreP, nombreMH, nombreEH, orden)
    VALUES (p_nombreR, p_nombreM, p_nombreE, p_hito2, p_parroquia2, p_nombreM, p_nombreE, 2);
END;
/

-- 3.3. RF-21: Actualizar metadatos de una ruta
CREATE OR REPLACE PROCEDURE sp_actualizar_ruta (
    p_nombreR         IN VARCHAR2,
    p_nombreM         IN VARCHAR2,
    p_nombreE         IN VARCHAR2,
    p_duracion        IN NUMBER,
    p_mejorHoraInicio IN VARCHAR2,
    p_nivelDificultad IN VARCHAR2
)
IS
BEGIN
    UPDATE Ruta
    SET duracion        = p_duracion,
        mejorHoraInicio = p_mejorHoraInicio,
        nivelDificultad = p_nivelDificultad
    WHERE nombreR = p_nombreR
      AND nombreM = p_nombreM
      AND nombreE = p_nombreE;

    IF SQL%ROWCOUNT = 0 THEN
        RAISE_APPLICATION_ERROR(-20120, 'Ruta no encontrada para actualizar.');
    END IF;
END;
/

-- 3.4. RF-21: Agregar un hito al final de una ruta
CREATE OR REPLACE PROCEDURE sp_agregar_hito_ruta (
    p_nombreR IN VARCHAR2,
    p_nombreM IN VARCHAR2,
    p_nombreE IN VARCHAR2,
    p_nombreH IN VARCHAR2,
    p_nombreP IN VARCHAR2,
    p_nombreMH IN VARCHAR2,
    p_nombreEH IN VARCHAR2
)
IS
    v_next_orden NUMBER;
BEGIN
    SELECT NVL(MAX(orden), 0) + 1 INTO v_next_orden
    FROM SeConformaPor
    WHERE nombreR = p_nombreR AND nombreM = p_nombreM AND nombreE = p_nombreE;

    INSERT INTO SeConformaPor (nombreR, nombreM, nombreE, nombreH, nombreP, nombreMH, nombreEH, orden)
    VALUES (p_nombreR, p_nombreM, p_nombreE, p_nombreH, p_nombreP, p_nombreMH, p_nombreEH, v_next_orden);
END;
/

-- 3.5. RF-21: Quitar un hito de una ruta manteniendo minimo 2 hitos y sin huecos en sus ordenes
CREATE OR REPLACE PROCEDURE sp_quitar_hito_ruta (
    p_nombreR IN VARCHAR2,
    p_nombreM IN VARCHAR2,
    p_nombreE IN VARCHAR2,
    p_orden   IN NUMBER
)
IS
    v_total NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_total
    FROM SeConformaPor
    WHERE nombreR = p_nombreR AND nombreM = p_nombreM AND nombreE = p_nombreE;

    IF v_total <= 2 THEN
        RAISE_APPLICATION_ERROR(-20121, 'No se puede quitar: toda ruta debe conservar minimo 2 hitos.');
    END IF;

    IF p_orden < 1 OR p_orden > v_total THEN
        RAISE_APPLICATION_ERROR(-20122, 'Posicion de hito invalida.');
    END IF;

    IF p_orden = v_total THEN
        DELETE FROM SeConformaPor
        WHERE nombreR = p_nombreR AND nombreM = p_nombreM AND nombreE = p_nombreE AND orden = p_orden;
    ELSE
        -- Mover el elemento q quiero borrar a la ultima posicion y correr los demas hacia arriba
        UPDATE SeConformaPor
        SET orden = CASE WHEN orden = p_orden THEN v_total ELSE orden - 1 END
        WHERE nombreR = p_nombreR AND nombreM = p_nombreM AND nombreE = p_nombreE AND orden >= p_orden;

        DELETE FROM SeConformaPor
        WHERE nombreR = p_nombreR AND nombreM = p_nombreM AND nombreE = p_nombreE AND orden = v_total;
    END IF;
END;
/

-- 3.6. RF-21: Reordenar dos hitos dentro de una ruta
CREATE OR REPLACE PROCEDURE sp_reordenar_hito_ruta (
    p_nombreR IN VARCHAR2,
    p_nombreM IN VARCHAR2,
    p_nombreE IN VARCHAR2,
    p_orden_a IN NUMBER,
    p_orden_b IN NUMBER
)
IS
BEGIN
    IF p_orden_a = p_orden_b THEN
        RETURN;
    END IF;

    UPDATE SeConformaPor
    SET orden = CASE
        WHEN orden = p_orden_a THEN p_orden_b
        WHEN orden = p_orden_b THEN p_orden_a
        ELSE orden
    END
    WHERE nombreR = p_nombreR
      AND nombreM = p_nombreM
      AND nombreE = p_nombreE
      AND orden IN (p_orden_a, p_orden_b);
END;
/

-- 3.7. RF-21: Adscribir guia a una ruta
CREATE OR REPLACE PROCEDURE sp_asignar_guia_ruta (
    p_codLicencia IN VARCHAR2,
    p_nroRegistro IN VARCHAR2,
    p_nombreR     IN VARCHAR2,
    p_nombreM     IN VARCHAR2,
    p_nombreE     IN VARCHAR2
)
IS
BEGIN
    INSERT INTO Adscribe (codLicencia, nroRegistro, nombreR, nombreM, nombreE)
    VALUES (p_codLicencia, p_nroRegistro, p_nombreR, p_nombreM, p_nombreE);
END;
/

-- 3.8. RF-24: Eliminar ruta dinamica respetando dependencias (recorridos)
CREATE OR REPLACE PROCEDURE sp_eliminar_ruta_dinamica (
    p_nombreR IN VARCHAR2,
    p_nombreM IN VARCHAR2,
    p_nombreE IN VARCHAR2
)
IS
    v_es_dinamica NUMBER := 0;
    v_recorridos  NUMBER := 0;
BEGIN
    SELECT COUNT(*) INTO v_es_dinamica
    FROM RutaDinamica
    WHERE nombreR = p_nombreR AND nombreM = p_nombreM AND nombreE = p_nombreE;

    IF v_es_dinamica = 0 THEN
        RAISE_APPLICATION_ERROR(-20123, 'Solo se permite eliminar rutas dinamicas mediante esta operacion.');
    END IF;

    SELECT COUNT(*) INTO v_recorridos
    FROM Recorrido
    WHERE nombreR = p_nombreR AND nombreM = p_nombreM AND nombreE = p_nombreE;

    IF v_recorridos > 0 THEN
        RAISE_APPLICATION_ERROR(-20124, 'La ruta dinamica posee historial de recorridos y no puede eliminarse.');
    END IF;

    DELETE FROM Ruta
    WHERE nombreR = p_nombreR AND nombreM = p_nombreM AND nombreE = p_nombreE;
END;
/

-- 3.9. RF-13 / RF-22 / RF-24: CRUD de Vias
CREATE OR REPLACE PROCEDURE sp_registrar_via (
    p_nombre           IN  VARCHAR2,
    p_tipo             IN  VARCHAR2,
    p_condicionTerreno IN  VARCHAR2,
    p_longitud         IN  NUMBER,
    p_latitud          IN  NUMBER,
    p_elevacion        IN  NUMBER,
    p_modo_inicial     IN  VARCHAR2,
    p_idV_out          OUT NUMBER
)
IS
BEGIN
    INSERT INTO Via (nombre, tipo, estadoOperativo, condicionTerreno, longitud, latitud, elevacion)
    VALUES (p_nombre, p_tipo, 'operativa', p_condicionTerreno, p_longitud, p_latitud, p_elevacion)
    RETURNING idV INTO p_idV_out;

    IF p_modo_inicial IS NOT NULL THEN
        INSERT INTO Modos (idV, valor) VALUES (p_idV_out, p_modo_inicial);
    END IF;
END;
/

CREATE OR REPLACE PROCEDURE sp_actualizar_via (
    p_idV              IN NUMBER,
    p_estadoOperativo  IN VARCHAR2,
    p_condicionTerreno IN VARCHAR2
)
IS
BEGIN
    UPDATE Via
    SET estadoOperativo  = p_estadoOperativo,
        condicionTerreno = p_condicionTerreno
    WHERE idV = p_idV;

    IF SQL%ROWCOUNT = 0 THEN
        RAISE_APPLICATION_ERROR(-20125, 'Via no encontrada.');
    END IF;
END;
/

CREATE OR REPLACE PROCEDURE sp_eliminar_via (
    p_idV IN NUMBER
)
IS
    v_rutas NUMBER := 0;
BEGIN
    SELECT COUNT(*) INTO v_rutas FROM SeDesplegaEn WHERE idV = p_idV;
    IF v_rutas > 0 THEN
        RAISE_APPLICATION_ERROR(-20126, 'No se puede eliminar la via porque esta asociada a rutas.');
    END IF;

    DELETE FROM Via WHERE idV = p_idV;
END;
/

-- 3.10. RF-14 / RF-22 / RF-24: CRUD de Paradas de Transporte
CREATE OR REPLACE PROCEDURE sp_registrar_parada (
    p_codPT             IN VARCHAR2,
    p_nombrePT          IN VARCHAR2,
    p_modalidad         IN VARCHAR2,
    p_tarifaBasica      IN NUMBER,
    p_nivelDiscapacidad IN VARCHAR2,
    p_longitud          IN NUMBER,
    p_latitud           IN NUMBER,
    p_elevacion         IN NUMBER,
    p_frecuencia        IN NUMBER,
    p_capacidadAforo    IN NUMBER,
    p_apertura          IN VARCHAR2,
    p_cierre            IN VARCHAR2,
    p_idV               IN NUMBER,
    p_equipamiento      IN VARCHAR2 DEFAULT NULL
)
IS
BEGIN
    INSERT INTO ParadaTransporte (
        codPT, nombrePT, modalidad, tarifaBasica, nivelDiscapacidad,
        longitud, latitud, elevacion, estadoOperativo, frecuencia,
        capacidadAforo, apertura, cierre
    ) VALUES (
        p_codPT, p_nombrePT, p_modalidad, p_tarifaBasica, p_nivelDiscapacidad,
        p_longitud, p_latitud, p_elevacion, 'activa', p_frecuencia,
        p_capacidadAforo, p_apertura, p_cierre
    );

    INSERT INTO LocalizadaEn (codPT, idV) VALUES (p_codPT, p_idV);

    IF p_equipamiento IS NOT NULL THEN
        INSERT INTO Equipamiento (codPT, valor) VALUES (p_codPT, p_equipamiento);
    END IF;
END;
/

CREATE OR REPLACE PROCEDURE sp_actualizar_parada (
    p_codPT           IN VARCHAR2,
    p_estadoOperativo IN VARCHAR2,
    p_tarifaBasica    IN NUMBER,
    p_frecuencia      IN NUMBER,
    p_apertura        IN VARCHAR2,
    p_cierre          IN VARCHAR2
)
IS
BEGIN
    UPDATE ParadaTransporte
    SET estadoOperativo = p_estadoOperativo,
        tarifaBasica    = p_tarifaBasica,
        frecuencia      = p_frecuencia,
        apertura        = p_apertura,
        cierre          = p_cierre
    WHERE codPT = p_codPT;

    IF SQL%ROWCOUNT = 0 THEN
        RAISE_APPLICATION_ERROR(-20127, 'Parada no encontrada.');
    END IF;
END;
/

CREATE OR REPLACE PROCEDURE sp_eliminar_parada (
    p_codPT IN VARCHAR2
)
IS
    v_transbordo NUMBER := 0;
BEGIN
    SELECT COUNT(*) INTO v_transbordo FROM EsTransbordoDe WHERE codPT = p_codPT;
    IF v_transbordo > 0 THEN
        RAISE_APPLICATION_ERROR(-20128, 'No se puede eliminar la parada porque es punto de transbordo en una ruta.');
    END IF;

    DELETE FROM AllegadaA WHERE codPT = p_codPT;
    DELETE FROM ParadaTransporte WHERE codPT = p_codPT;
END;
/

-- 3.11. RF-15 / RF-23: Gestion de Incidencias
CREATE OR REPLACE PROCEDURE sp_reportar_incidencia (
    p_descripcion             IN  VARCHAR2,
    p_fechaEstimadaResolucion IN  DATE,
    p_nivelSeveridad          IN  VARCHAR2,
    p_idUsuario               IN  NUMBER,
    p_idV                     IN  NUMBER   DEFAULT NULL,
    p_nombreH                 IN  VARCHAR2 DEFAULT NULL,
    p_nombreP                 IN  VARCHAR2 DEFAULT NULL,
    p_nombreMH                IN  VARCHAR2 DEFAULT NULL,
    p_nombreEH                IN  VARCHAR2 DEFAULT NULL,
    p_numReporte_out          OUT NUMBER
)
IS
    v_rifI Institucion.rifI%TYPE := NULL;
    v_estado VARCHAR2(15) := 'preliminar';
    v_fechaVerif DATE := NULL;
BEGIN
    BEGIN
        SELECT rifI INTO v_rifI FROM Institucion WHERE idUsuario = p_idUsuario;
        v_estado := 'activo';
        v_fechaVerif := TRUNC(SYSDATE);
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            v_rifI := NULL;
            v_estado := 'preliminar';
            v_fechaVerif := NULL;
    END;

    INSERT INTO Incidencia (
        descripcion, fechaDeteccion, horaDeteccion, fechaEstimadaResolucion,
        nivelSeveridad, estadoOperativo, fechaVerificacion, rifIVerifica,
        idUsuario, idV, nombreH, nombreP, nombreMH, nombreEH
    ) VALUES (
        p_descripcion,
        TRUNC(SYSDATE),
        TO_CHAR(SYSDATE, 'HH24:MI'),
        TRUNC(p_fechaEstimadaResolucion),
        p_nivelSeveridad,
        v_estado,
        v_fechaVerif,
        v_rifI,
        p_idUsuario,
        p_idV,
        p_nombreH,
        p_nombreP,
        p_nombreMH,
        p_nombreEH
    )
    RETURNING numReporte INTO p_numReporte_out;
END;
/

CREATE OR REPLACE PROCEDURE sp_verificar_incidencia (
    p_numReporte     IN NUMBER,
    p_rifIVerifica   IN VARCHAR2,
    p_nivelSeveridad IN VARCHAR2
)
IS
BEGIN
    UPDATE Incidencia
    SET estadoOperativo   = 'activo',
        fechaVerificacion = TRUNC(SYSDATE),
        rifIVerifica      = p_rifIVerifica,
        nivelSeveridad    = p_nivelSeveridad
    WHERE numReporte = p_numReporte
      AND estadoOperativo = 'preliminar';

    IF SQL%ROWCOUNT = 0 THEN
        RAISE_APPLICATION_ERROR(-20129, 'La incidencia no existe o no esta en estado preliminar.');
    END IF;
END;
/

CREATE OR REPLACE PROCEDURE sp_prorrogar_incidencia (
    p_numReporte            IN NUMBER,
    p_fechaNuevaProrroga    IN DATE,
    p_justificacionProrroga IN VARCHAR2
)
IS
BEGIN
    UPDATE Incidencia
    SET fechaNuevaProrroga    = TRUNC(p_fechaNuevaProrroga),
        justificacionProrroga = p_justificacionProrroga
    WHERE numReporte = p_numReporte
      AND estadoOperativo IN ('preliminar', 'activo');

    IF SQL%ROWCOUNT = 0 THEN
        RAISE_APPLICATION_ERROR(-20130, 'No se pudo prorrogar la incidencia.');
    END IF;
END;
/

CREATE OR REPLACE PROCEDURE sp_cerrar_incidencia (
    p_numReporte IN NUMBER,
    p_rifICierra IN VARCHAR2
)
IS
BEGIN
    UPDATE Incidencia
    SET estadoOperativo = 'resuelto',
        fechaCierre     = TRUNC(SYSDATE),
        rifICierra      = p_rifICierra
    WHERE numReporte = p_numReporte
      AND estadoOperativo <> 'resuelto';

    IF SQL%ROWCOUNT = 0 THEN
        RAISE_APPLICATION_ERROR(-20131, 'La incidencia no existe o ya esta resuelta.');
    END IF;
END;
/

-- 3.12. RF-16: Historial de Recorridos
CREATE OR REPLACE PROCEDURE sp_iniciar_recorrido (
    p_nombreR         IN  VARCHAR2,
    p_nombreM         IN  VARCHAR2,
    p_nombreE         IN  VARCHAR2,
    p_docIdentidadVis IN  VARCHAR2,
    p_idR_out         OUT NUMBER
)
IS
BEGIN
    INSERT INTO Recorrido (fechaInicio, completado, nombreR, nombreM, nombreE, docIdentidadVis)
    VALUES (TRUNC(SYSDATE), 'N', p_nombreR, p_nombreM, p_nombreE, p_docIdentidadVis)
    RETURNING idR INTO p_idR_out;
END;
/

CREATE OR REPLACE PROCEDURE sp_completar_recorrido (
    p_idR IN NUMBER
)
IS
BEGIN
    UPDATE Recorrido
    SET completado = 'S',
        fechaFin   = GREATEST(TRUNC(SYSDATE), fechaInicio)
    WHERE idR = p_idR
      AND completado = 'N';

    IF SQL%ROWCOUNT = 0 THEN
        RAISE_APPLICATION_ERROR(-20132, 'Recorrido no encontrado o ya completado.');
    END IF;
END;
/