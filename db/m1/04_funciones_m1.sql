-- =====================================================================
-- RutasVenezuela - MODULO 1: Hitos, Territorio y Realidad Aumentada
-- Responsable: Juan Gonzalez
-- Script 4: Funciones PL/SQL (M1)
-- =====================================================================

-- 1. Funcion de calculo de distancia tridimensional en metros (RF-07, RF-43)
-- Combina la distancia geodesica horizontal (formula de Haversine) con la
-- diferencia vertical de elevacion/altitud mediante teorema de Pitagoras.
CREATE OR REPLACE FUNCTION fn_distancia_3d (
    p_lat1  IN NUMBER,
    p_lon1  IN NUMBER,
    p_elev1 IN NUMBER,
    p_lat2  IN NUMBER,
    p_lon2  IN NUMBER,
    p_elev2 IN NUMBER
) RETURN NUMBER DETERMINISTIC AS
    c_radio_tierra CONSTANT NUMBER := 6371000; -- metros
    c_pi           CONSTANT NUMBER := 3.141592653589793;
    v_dlat         NUMBER;
    v_dlon         NUMBER;
    v_lat1_rad     NUMBER;
    v_lat2_rad     NUMBER;
    v_a            NUMBER;
    v_dist_horiz   NUMBER;
    v_dist_vert    NUMBER;
BEGIN
    v_lat1_rad := p_lat1 * c_pi / 180;
    v_lat2_rad := p_lat2 * c_pi / 180;
    v_dlat     := (p_lat2 - p_lat1) * c_pi / 180;
    v_dlon     := (p_lon2 - p_lon1) * c_pi / 180;

    v_a := POWER(SIN(v_dlat / 2), 2)
         + COS(v_lat1_rad) * COS(v_lat2_rad) * POWER(SIN(v_dlon / 2), 2);

    v_dist_horiz := 2 * c_radio_tierra * ATAN2(SQRT(v_a), SQRT(1 - v_a));
    v_dist_vert  := NVL(p_elev2, 0) - NVL(p_elev1, 0);

    RETURN ROUND(SQRT(POWER(v_dist_horiz, 2) + POWER(v_dist_vert, 2)), 2);
END fn_distancia_3d;
/

-- 2. Funcion para verificar si un hito esta disponible hoy y a esta hora (RF-06)
-- Retorna 'S' si estadoOperativo = 'disponible' y (libreAcceso = 'S' o
-- existe un horario activo para el dia y hora indicados); 'N' en caso contrario.
CREATE OR REPLACE FUNCTION fn_hito_disponible_hoy (
    p_nombreH IN Hito.nombreH%TYPE,
    p_nombreP IN Hito.nombreP%TYPE,
    p_nombreM IN Hito.nombreM%TYPE,
    p_nombreE IN Hito.nombreE%TYPE,
    p_fecha   IN DATE DEFAULT SYSDATE
) RETURN CHAR AS
    v_estado      Hito.estadoOperativo%TYPE;
    v_libre       Hito.libreAcceso%TYPE;
    v_dia_num     NUMBER;
    v_dia_nombre  VARCHAR2(15);
    v_hora_actual VARCHAR2(5);
    v_en_horario  NUMBER := 0;
BEGIN
    SELECT estadoOperativo, libreAcceso
        INTO v_estado, v_libre
    FROM Hito
    WHERE nombreH = p_nombreH
        AND nombreP = p_nombreP
        AND nombreM = p_nombreM
        AND nombreE = p_nombreE;
    IF v_estado != 'disponible' THEN
        RETURN 'N';
    END IF;
    IF v_libre = 'S' THEN
        RETURN 'S';
    END IF;
    -- Dia de la semana independiente del idioma de sesion NLS (1=Domingo .. 7=Sabado)
    v_dia_num := TO_NUMBER(TO_CHAR(p_fecha, 'D', 'NLS_DATE_LANGUAGE=AMERICAN'));
    v_dia_nombre := CASE v_dia_num
        WHEN 1 THEN 'Domingo'
        WHEN 2 THEN 'Lunes'
        WHEN 3 THEN 'Martes'
        WHEN 4 THEN 'Miercoles'
        WHEN 5 THEN 'Jueves'
        WHEN 6 THEN 'Viernes'
        WHEN 7 THEN 'Sabado'
    END;
    v_hora_actual := TO_CHAR(p_fecha, 'HH24:MI');
    SELECT COUNT(*)
        INTO v_en_horario
    FROM Horario
    WHERE nombreH = p_nombreH
        AND nombreP = p_nombreP
        AND nombreM = p_nombreM
        AND nombreE = p_nombreE
        AND dia = v_dia_nombre
        AND v_hora_actual 
            BETWEEN horaApertura 
        AND horaCierre;
    IF v_en_horario > 0 THEN
        RETURN 'S';
    ELSE
        RETURN 'N';
    END IF;
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RETURN 'N';
END fn_hito_disponible_hoy;
/