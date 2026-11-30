-- =====================================================================
-- RutasVenezuela - MODULO 2: Rutas, Vias, Paradas e Incidencias
-- Responsable: Amelie Moreno
-- Script 4: FUNCIONES
-- =====================================================================

-- Hacer diferible la restriccion unica de orden para permitir reordenamiento
-- atomico dentro de transacciones PL/SQL sin colision intermedia (ORA-00001).
BEGIN
    EXECUTE IMMEDIATE 'ALTER TABLE SeConformaPor DROP CONSTRAINT uq_seconformapor_orden';
    EXECUTE IMMEDIATE 'ALTER TABLE SeConformaPor ADD CONSTRAINT uq_seconformapor_orden UNIQUE (nombreR, nombreM, nombreE, orden) DEFERRABLE INITIALLY DEFERRED';
EXCEPTION
    WHEN OTHERS THEN NULL;
END;
/

-- 1.1. Verifica si una ruta tiene todas sus vias operativas y sin incidencias
--      activas en sus vias ni en sus hitos (RF-18, RF-42).
CREATE OR REPLACE FUNCTION fn_ruta_operativa (
    p_nombreR IN VARCHAR2,
    p_nombreM IN VARCHAR2,
    p_nombreE IN VARCHAR2
) RETURN CHAR
IS
    v_vias_malas       NUMBER := 0;
    v_incidencias_vias NUMBER := 0;
    v_incidencias_hitos NUMBER := 0;
BEGIN
    SELECT COUNT(*) INTO v_vias_malas
    FROM SeDesplegaEn s
    JOIN Via v ON v.idV = s.idV
    WHERE s.nombreR = p_nombreR
      AND s.nombreM = p_nombreM
      AND s.nombreE = p_nombreE
      AND v.estadoOperativo <> 'operativa';

    IF v_vias_malas > 0 THEN
        RETURN 'N';
    END IF;

    SELECT COUNT(*) INTO v_incidencias_vias
    FROM SeDesplegaEn s
    JOIN Incidencia i ON i.idV = s.idV
    WHERE s.nombreR = p_nombreR
      AND s.nombreM = p_nombreM
      AND s.nombreE = p_nombreE
      AND i.estadoOperativo = 'activo';

    IF v_incidencias_vias > 0 THEN
        RETURN 'N';
    END IF;

    SELECT COUNT(*) INTO v_incidencias_hitos
    FROM SeConformaPor scp
    JOIN Incidencia i
      ON i.nombreH  = scp.nombreH
     AND i.nombreP  = scp.nombreP
     AND i.nombreMH = scp.nombreMH
     AND i.nombreEH = scp.nombreEH
    WHERE scp.nombreR = p_nombreR
      AND scp.nombreM = p_nombreM
      AND scp.nombreE = p_nombreE
      AND i.estadoOperativo = 'activo';

    IF v_incidencias_hitos > 0 THEN
        RETURN 'N';
    END IF;

    RETURN 'S';
END;
/

-- 1.2. Cuenta las incidencias activas o preliminares que afectan a una ruta (RF-42).
CREATE OR REPLACE FUNCTION fn_contar_incidencias_ruta (
    p_nombreR IN VARCHAR2,
    p_nombreM IN VARCHAR2,
    p_nombreE IN VARCHAR2
) RETURN NUMBER
IS
    v_total_vias   NUMBER := 0;
    v_total_hitos  NUMBER := 0;
BEGIN
    SELECT COUNT(*)
      INTO v_total_vias
      FROM SeDesplegaEn s
      JOIN Incidencia i ON i.idV = s.idV
     WHERE s.nombreR = p_nombreR
       AND s.nombreM = p_nombreM
       AND s.nombreE = p_nombreE
       AND i.estadoOperativo IN ('preliminar', 'activo');

    SELECT COUNT(*)
      INTO v_total_hitos
      FROM SeConformaPor scp
      JOIN Incidencia i
        ON i.nombreH  = scp.nombreH
       AND i.nombreP  = scp.nombreP
       AND i.nombreMH = scp.nombreMH
       AND i.nombreEH = scp.nombreEH
     WHERE scp.nombreR = p_nombreR
       AND scp.nombreM = p_nombreM
       AND scp.nombreE = p_nombreE
       AND i.estadoOperativo IN ('preliminar', 'activo');

    RETURN v_total_vias + v_total_hitos;
END fn_contar_incidencias_ruta;
/

-- 1.3. Evalua si una ruta es apta para personas con movilidad reducida /
--      requerimientos de accesibilidad (RF-41).
CREATE OR REPLACE FUNCTION fn_ruta_accesible (
    p_nombreR IN VARCHAR2,
    p_nombreM IN VARCHAR2,
    p_nombreE IN VARCHAR2
) RETURN CHAR
IS
    v_vias_no_aptas    NUMBER := 0;
    v_paradas_no_aptas NUMBER := 0;
BEGIN
    -- Vias con escalinatas o terreno abrupto no son aptas para movilidad reducida
    SELECT COUNT(*) INTO v_vias_no_aptas
    FROM SeDesplegaEn s
    JOIN Via v ON v.idV = s.idV
    WHERE s.nombreR = p_nombreR
      AND s.nombreM = p_nombreM
      AND s.nombreE = p_nombreE
      AND (
          LOWER(v.condicionTerreno) LIKE '%escalinata%'
          OR LOWER(v.condicionTerreno) LIKE '%empinad%'
          OR LOWER(v.condicionTerreno) LIKE '%montan%'
          OR LOWER(v.condicionTerreno) LIKE '%irregular%'
      );

    IF v_vias_no_aptas > 0 THEN
        RETURN 'N';
    END IF;

    -- Paradas de transbordo asociadas deben tener nivel de accesibilidad adecuado
    SELECT COUNT(*) INTO v_paradas_no_aptas
    FROM EsTransbordoDe e
    JOIN ParadaTransporte p ON p.codPT = e.codPT
    WHERE e.nombreR = p_nombreR
      AND e.nombreM = p_nombreM
      AND e.nombreE = p_nombreE
      AND LOWER(p.nivelDiscapacidad) IN ('ninguna', 'no accesible', 'baja');

    IF v_paradas_no_aptas > 0 THEN
        RETURN 'N';
    END IF;

    RETURN 'S';
END;
/

-- 1.4. Calcula el tiempo estimado (en minutos) para llegar a una parada o
--      servicio considerando frecuencia promedio de espera y distancia (RF-19).
CREATE OR REPLACE FUNCTION fn_tiempo_llegada_parada (
    p_codPT        IN VARCHAR2,
    p_distancia_km IN NUMBER DEFAULT 1
) RETURN NUMBER
IS
    v_frecuencia ParadaTransporte.frecuencia%TYPE;
    v_modalidad  ParadaTransporte.modalidad%TYPE;
    v_vel_kmh    NUMBER := 20;
BEGIN
    SELECT frecuencia, modalidad
    INTO v_frecuencia, v_modalidad
    FROM ParadaTransporte
    WHERE codPT = p_codPT;

    IF LOWER(v_modalidad) IN ('metro', 'ferrocarril', 'teleferico') THEN
        v_vel_kmh := 35;
    ELSIF LOWER(v_modalidad) IN ('peatonal', 'caminata') THEN
        v_vel_kmh := 4.5;
    END IF;

    -- Tiempo de espera promedio
    RETURN ROUND((v_frecuencia / 2) + ((GREATEST(p_distancia_km, 0.1) / v_vel_kmh) * 60));
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RETURN NULL;
END;
/

-- 1.5. Puntaje de afinidad para el recomendador de recorridos (RF-40).
--      CRITERIO:
--      - Ruta que cumple el tiempo, operativa y con la dificultad deseada: score = 100.
--      - Ruta que cumple el tiempo, operativa, pero con otra dificultad: score = 80.
--      - Ruta que cumple el tiempo, no operativa y otra dificultad: score = 50.
--      - Ruta más larga que el tiempo máximo: score = 0.
CREATE OR REPLACE FUNCTION fn_puntuacion_recomendacion (
    p_nombreR          IN VARCHAR2,
    p_nombreM          IN VARCHAR2,
    p_nombreE          IN VARCHAR2,
    p_tiempo_max_min   IN NUMBER,
    p_solo_accesible   IN CHAR DEFAULT 'N',
    p_dificultad_pref  IN VARCHAR2 DEFAULT NULL
) RETURN NUMBER
IS
    v_duracion   Ruta.duracion%TYPE;
    v_dificultad Ruta.nivelDificultad%TYPE;
    v_score      NUMBER := 0;
BEGIN
    SELECT duracion, nivelDificultad
    INTO v_duracion, v_dificultad
    FROM Ruta
    WHERE nombreR = p_nombreR AND nombreM = p_nombreM AND nombreE = p_nombreE;

    IF p_tiempo_max_min IS NOT NULL AND v_duracion > p_tiempo_max_min THEN
        RETURN 0;
    END IF;

    IF p_solo_accesible = 'S' AND fn_ruta_accesible(p_nombreR, p_nombreM, p_nombreE) = 'N' THEN
        RETURN 0;
    END IF;

    v_score := 50;
    IF fn_ruta_operativa(p_nombreR, p_nombreM, p_nombreE) = 'S' THEN
        v_score := v_score + 30;
    END IF;
    IF p_dificultad_pref IS NOT NULL AND v_dificultad = p_dificultad_pref THEN
        v_score := v_score + 20;
    END IF;

    RETURN v_score;
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RETURN 0;
END;
/