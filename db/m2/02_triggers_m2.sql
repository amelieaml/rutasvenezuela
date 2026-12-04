-- =====================================================================
-- RutasVenezuela - MODULO 2: Rutas, Vias, Paradas e Incidencias
-- Responsable: Amelie Moreno
-- Script 2: TRIGGERS
-- =====================================================================

-- INCIDENCIAS

-- 1. Solo Visitante, Guia o Institucion pueden reportar incidencias, no Comercio.
CREATE OR REPLACE TRIGGER trg_inc_reportante
BEFORE INSERT OR UPDATE OF idUsuario ON Incidencia
FOR EACH ROW
DECLARE
    v_vis  NUMBER := 0;
    v_guia NUMBER := 0;
    v_inst NUMBER := 0;
BEGIN
    SELECT COUNT(*) INTO v_vis
    FROM Visitante
    WHERE idUsuario = :NEW.idUsuario;

    SELECT COUNT(*) INTO v_guia
    FROM Guia
    WHERE idUsuario = :NEW.idUsuario;

    SELECT COUNT(*) INTO v_inst
    FROM Institucion
    WHERE idUsuario = :NEW.idUsuario;

    IF (v_vis + v_guia + v_inst) = 0 THEN
        RAISE_APPLICATION_ERROR(-20201,
            'Solo un visitante, un guia o una institucion pueden reportar incidencias.');
    END IF;
END;
/

-- 2. Verificacion de incidencia segun quien reporta:
--    - Visitante/Guia: solo puede estar 'activo' o 'resuelto' si una
--      institucion la verifico; sin verificacion es 'preliminar'.
--    - Institucion: se considera confirmada desde el inicio.
-- ---------------------------------------------------------------------
CREATE OR REPLACE TRIGGER trg_inc_verificacion
BEFORE INSERT OR UPDATE ON Incidencia
FOR EACH ROW
DECLARE
    v_inst NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_inst
    FROM Institucion WHERE idUsuario = :NEW.idUsuario;

    IF v_inst = 0 THEN  -- reporto un visitante o un guia
        IF :NEW.fechaVerificacion IS NULL
            AND :NEW.estadoOperativo <> 'preliminar' THEN
            RAISE_APPLICATION_ERROR(-20202,
                'Una incidencia reportada por un visitante o guia sin verificar debe estar en estado preliminar.');
        END IF;
    ELSE                -- reporto una institucion: confirmada desde el inicio
        IF :NEW.estadoOperativo = 'preliminar' THEN
            RAISE_APPLICATION_ERROR(-20216,
                'Una incidencia reportada por una institucion nace confirmada (activo o resuelto), no preliminar.');
        END IF;
    END IF;
END;
/

-- 3. Una incidencia 'activo' solo se mantiene si su fecha estimada no ha
--    pasado, o si tiene prorroga justificada cuya fecha nueva no ha vencido.
CREATE OR REPLACE TRIGGER trg_inc_vigencia
BEFORE INSERT OR UPDATE ON Incidencia
FOR EACH ROW
WHEN (NEW.estadoOperativo = 'activo')
BEGIN
    IF :NEW.fechaEstimadaResolucion < TRUNC(SYSDATE)
        AND NOT (:NEW.fechaNuevaProrroga IS NOT NULL
                AND :NEW.justificacionProrroga IS NOT NULL
                AND :NEW.fechaNuevaProrroga >= TRUNC(SYSDATE)) THEN
        RAISE_APPLICATION_ERROR(-20203,
            'Incidencia activa vencida: debe prorrogarse con justificacion o cerrarse.');
    END IF;
END;
/

-- 4. Una ruta no puede ser fija y dinamica a la vez.
CREATE OR REPLACE TRIGGER trg_rutafija_disjunta
BEFORE INSERT OR UPDATE ON RutaFija
FOR EACH ROW
DECLARE
    v_n NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_n FROM RutaDinamica
    WHERE nombreR = :NEW.nombreR AND nombreM = :NEW.nombreM AND nombreE = :NEW.nombreE;
    IF v_n > 0 THEN
        RAISE_APPLICATION_ERROR(-20204, 'La ruta ya es dinamica; no puede ser fija.');
    END IF;
END;
/

CREATE OR REPLACE TRIGGER trg_rutadin_disjunta
BEFORE INSERT OR UPDATE ON RutaDinamica
FOR EACH ROW
DECLARE
    v_n NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_n FROM RutaFija
    WHERE nombreR = :NEW.nombreR AND nombreM = :NEW.nombreM AND nombreE = :NEW.nombreE;
    IF v_n > 0 THEN
        RAISE_APPLICATION_ERROR(-20205, 'La ruta ya es fija; no puede ser dinamica.');
    END IF;
END;
/

-- 5. El orden de los hitos en una ruta no puede tener huecos.
--    Ademas, una ruta con hitos no puede quedar con uno solo tras una baja.
CREATE OR REPLACE TRIGGER trg_scp_integridad
FOR INSERT OR UPDATE OR DELETE ON SeConformaPor
COMPOUND TRIGGER

    TYPE t_ruta  IS RECORD (r VARCHAR2(100), m VARCHAR2(100), e VARCHAR2(100));
    TYPE t_rutas IS TABLE OF t_ruta;
    g_rutas t_rutas := t_rutas();
    g_hubo_baja BOOLEAN := FALSE;

    PROCEDURE agregar(p_r VARCHAR2, p_m VARCHAR2, p_e VARCHAR2) IS
    BEGIN
        g_rutas.EXTEND;
        g_rutas(g_rutas.LAST).r := p_r;
        g_rutas(g_rutas.LAST).m := p_m;
        g_rutas(g_rutas.LAST).e := p_e;
    END;

    AFTER EACH ROW IS
    BEGIN
        IF DELETING OR UPDATING THEN
            agregar(:OLD.nombreR, :OLD.nombreM, :OLD.nombreE);
            g_hubo_baja := TRUE;
        END IF;
        IF INSERTING OR UPDATING THEN
            agregar(:NEW.nombreR, :NEW.nombreM, :NEW.nombreE);
        END IF;
    END AFTER EACH ROW;

    AFTER STATEMENT IS
        v_n   NUMBER;
        v_max NUMBER;
    BEGIN
        FOR i IN 1 .. g_rutas.COUNT LOOP
            SELECT COUNT(*), NVL(MAX(orden), 0) INTO v_n, v_max
            FROM SeConformaPor
            WHERE nombreR = g_rutas(i).r
              AND nombreM = g_rutas(i).m
              AND nombreE = g_rutas(i).e;

            IF v_n > 0 AND v_max <> v_n THEN
                RAISE_APPLICATION_ERROR(-20206,
                    'El orden de los hitos de la ruta ' || g_rutas(i).r ||
                    ' tiene huecos: debe ir de 1 a n sin saltos.');
            END IF;
            IF g_hubo_baja AND v_n = 1 THEN
                RAISE_APPLICATION_ERROR(-20207,
                    'Una ruta debe tener al menos dos hitos (ruta ' || g_rutas(i).r || ').');
            END IF;
        END LOOP;
    END AFTER STATEMENT;

END trg_scp_integridad;
/

-- 6. Una parada solo puede ser punto de transbordo si esta 'activa' y
--    ninguna de sus vias tiene cierre total por mantenimiento.

-- 6a. Al registrar la parada como transbordo
CREATE OR REPLACE TRIGGER trg_transbordo_valido
BEFORE INSERT OR UPDATE ON EsTransbordoDe
FOR EACH ROW
DECLARE
    v_estado ParadaTransporte.estadoOperativo%TYPE;
    v_cierre NUMBER;
BEGIN
    SELECT estadoOperativo INTO v_estado
    FROM ParadaTransporte WHERE codPT = :NEW.codPT;

    IF v_estado <> 'activa' THEN
        RAISE_APPLICATION_ERROR(-20208,
            'La parada ' || :NEW.codPT || ' no esta activa; no puede ser punto de transbordo.');
    END IF;

    SELECT COUNT(*) INTO v_cierre
    FROM LocalizadaEn l JOIN Via v ON v.idV = l.idV
    WHERE l.codPT = :NEW.codPT
      AND v.estadoOperativo = 'cierre total por mantenimiento';

    IF v_cierre > 0 THEN
        RAISE_APPLICATION_ERROR(-20209,
            'La parada ' || :NEW.codPT || ' tiene una via con cierre total; no puede ser transbordo.');
    END IF;
EXCEPTION
    WHEN NO_DATA_FOUND THEN NULL;  -- para que la FK reporte la parada inexistente
END;
/

-- 6b. Al cambiar el estado de una parada que ya es transbordo
CREATE OR REPLACE TRIGGER trg_parada_estado_transbordo
BEFORE UPDATE OF estadoOperativo ON ParadaTransporte
FOR EACH ROW
WHEN (NEW.estadoOperativo <> 'activa')
DECLARE
    v_n NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_n FROM EsTransbordoDe WHERE codPT = :NEW.codPT;
    IF v_n > 0 THEN
        RAISE_APPLICATION_ERROR(-20210,
            'La parada ' || :NEW.codPT || ' es punto de transbordo de alguna ruta; debe seguir activa. Quitala primero de esas rutas.');
    END IF;
END;
/

-- 6c. Al poner una via en cierre total
CREATE OR REPLACE TRIGGER trg_via_cierre_transbordo
BEFORE UPDATE OF estadoOperativo ON Via
FOR EACH ROW
WHEN (NEW.estadoOperativo = 'cierre total por mantenimiento')
DECLARE
    v_n NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_n
    FROM LocalizadaEn l JOIN EsTransbordoDe t ON t.codPT = l.codPT
    WHERE l.idV = :NEW.idV;
    IF v_n > 0 THEN
        RAISE_APPLICATION_ERROR(-20211,
            'La via tiene paradas que son puntos de transbordo; no puede tener cierre total.');
    END IF;
END;
/

-- 6d. Al asociar una parada (transbordo) a una via en cierre total
CREATE OR REPLACE TRIGGER trg_loc_transbordo
BEFORE INSERT OR UPDATE ON LocalizadaEn
FOR EACH ROW
DECLARE
    v_estado Via.estadoOperativo%TYPE;
    v_n      NUMBER;
BEGIN
    SELECT estadoOperativo INTO v_estado FROM Via WHERE idV = :NEW.idV;
    IF v_estado = 'cierre total por mantenimiento' THEN
        SELECT COUNT(*) INTO v_n FROM EsTransbordoDe WHERE codPT = :NEW.codPT;
        IF v_n > 0 THEN
            RAISE_APPLICATION_ERROR(-20212,
                'La parada es punto de transbordo; no puede ubicarse en una via con cierre total.');
        END IF;
    END IF;
EXCEPTION
    WHEN NO_DATA_FOUND THEN NULL;  -- para que la FK reporte la via inexistente
END;
/

-- 7. Una parada siempre tiene que estar localizada en al menos una via.
CREATE OR REPLACE TRIGGER trg_localizadaen_min_via
AFTER DELETE ON LocalizadaEn
DECLARE
    v_huerfanas NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_huerfanas
    FROM ParadaTransporte p
    WHERE NOT EXISTS (
        SELECT 1 FROM LocalizadaEn l WHERE l.codPT = p.codPT
    );

    IF v_huerfanas > 0 THEN
        RAISE_APPLICATION_ERROR(-20214,
            'Toda parada debe permanecer localizada en al menos una via.');
    END IF;
END;
/

-- 8. Una ruta siempre tiene que estar localizada en al menos una via.
CREATE OR REPLACE TRIGGER trg_sedesplegaen_min_via
AFTER DELETE ON SeDesplegaEn
DECLARE
    v_huerfanas NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_huerfanas
    FROM Ruta r
    WHERE NOT EXISTS (
        SELECT 1 FROM SeDesplegaEn s
        WHERE s.nombreR = r.nombreR
          AND s.nombreM = r.nombreM
          AND s.nombreE = r.nombreE
    );

    IF v_huerfanas > 0 THEN
        RAISE_APPLICATION_ERROR(-20215,
            'Toda ruta debe desplegarse en al menos una via.');
    END IF;
END;
/