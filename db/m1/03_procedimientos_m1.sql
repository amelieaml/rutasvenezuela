-- =====================================================================
-- RutasVenezuela - MODULO 1: Hitos, Territorio y Realidad Aumentada
-- Responsable: Juan Gonzalez
-- Script 3: Procedimientos almacenados (M1)
-- =====================================================================

-- 1. Registrar territorio completo (Estado -> Municipio -> Parroquia)
-- Garantiza las Reglas 5 y 6 en una sola transaccion atomica (RF-02).
CREATE OR REPLACE PROCEDURE sp_registrar_territorio (
    p_nombreE IN Estado.nombreE%TYPE,
    p_nombreM IN Municipio.nombreM%TYPE,
    p_nombreP IN Parroquia.nombreP%TYPE
) AS
    v_existe NUMBER;
BEGIN
    SELECT COUNT(*) 
        INTO v_existe 
    FROM Estado 
    WHERE nombreE = p_nombreE;
    IF v_existe = 0 THEN
        INSERT INTO Estado (nombreE) 
            VALUES (p_nombreE);
    END IF;
    SELECT COUNT(*) 
        INTO v_existe
    FROM Municipio
    WHERE nombreM = p_nombreM 
        AND nombreE = p_nombreE;
    IF v_existe = 0 THEN
        INSERT INTO Municipio (nombreM, nombreE) 
            VALUES (p_nombreM, p_nombreE);
    END IF;
    SELECT COUNT(*) 
        INTO v_existe
    FROM Parroquia
    WHERE nombreP = p_nombreP 
        AND nombreM = p_nombreM 
        AND nombreE = p_nombreE;
    IF v_existe = 0 THEN
        INSERT INTO Parroquia (nombreP, nombreM, nombreE)
            VALUES (p_nombreP, p_nombreM, p_nombreE);
    END IF;
    COMMIT;
EXCEPTION
    WHEN OTHERS THEN ROLLBACK;
    RAISE;
END sp_registrar_territorio;
/

-- 2. Registrar un hito junto con su categoria inicial obligatoria (RF-01, RF-03, Regla 9)
CREATE OR REPLACE PROCEDURE sp_registrar_hito (
    p_nombreH         IN Hito.nombreH%TYPE,
    p_nombreP         IN Hito.nombreP%TYPE,
    p_nombreM         IN Hito.nombreM%TYPE,
    p_nombreE         IN Hito.nombreE%TYPE,
    p_estadoOperativo IN Hito.estadoOperativo%TYPE DEFAULT 'disponible',
    p_libreAcceso     IN Hito.libreAcceso%TYPE,
    p_latitud         IN Hito.latitud%TYPE,
    p_longitud        IN Hito.longitud%TYPE,
    p_elevacion       IN Hito.elevacion%TYPE DEFAULT NULL,
    p_nombreC         IN Categoria.nombreC%TYPE
) AS
    v_existe_cat NUMBER;
BEGIN
    -- Si la categoria no existe aun, la creamos
    SELECT COUNT(*) 
        INTO v_existe_cat 
    FROM Categoria 
    WHERE nombreC = p_nombreC;
    IF v_existe_cat = 0 THEN
        INSERT INTO Categoria (nombreC) 
            VALUES (p_nombreC);
    END IF;
    INSERT INTO Hito (
        nombreH, nombreP, nombreM, nombreE,
        estadoOperativo, libreAcceso, latitud, longitud, elevacion
    ) VALUES (
        p_nombreH, p_nombreP, p_nombreM, p_nombreE,
        NVL(p_estadoOperativo, 'disponible'), p_libreAcceso,
        p_latitud, p_longitud, p_elevacion
    );
    -- Asignamos su primera categoria obligatoria (Regla 9)
    INSERT INTO Pertenece (nombreH, nombreP, nombreM, nombreE, nombreC)
        VALUES (p_nombreH, p_nombreP, p_nombreM, p_nombreE, p_nombreC);
    -- Sin COMMIT: el llamador controla la transaccion completa.
EXCEPTION
    WHEN OTHERS THEN ROLLBACK;
    RAISE;
END sp_registrar_hito;
/

-- 3. Actualizar estado operativo o coordenadas de un hito (RF-08)
CREATE OR REPLACE PROCEDURE sp_actualizar_hito (
    p_nombreH         IN Hito.nombreH%TYPE,
    p_nombreP         IN Hito.nombreP%TYPE,
    p_nombreM         IN Hito.nombreM%TYPE,
    p_nombreE         IN Hito.nombreE%TYPE,
    p_estadoOperativo IN Hito.estadoOperativo%TYPE DEFAULT NULL,
    p_libreAcceso     IN Hito.libreAcceso%TYPE DEFAULT NULL,
    p_latitud         IN Hito.latitud%TYPE DEFAULT NULL,
    p_longitud        IN Hito.longitud%TYPE DEFAULT NULL,
    p_elevacion       IN Hito.elevacion%TYPE DEFAULT NULL
) AS
BEGIN
    UPDATE Hito
        SET estadoOperativo = NVL(p_estadoOperativo, estadoOperativo),
            libreAcceso     = NVL(p_libreAcceso, libreAcceso),
            latitud         = NVL(p_latitud, latitud),
            longitud        = NVL(p_longitud, longitud),
            elevacion       = NVL(p_elevacion, elevacion)
    WHERE nombreH = p_nombreH
        AND nombreP = p_nombreP
        AND nombreM = p_nombreM
        AND nombreE = p_nombreE;
    IF SQL%ROWCOUNT = 0 THEN
        RAISE_APPLICATION_ERROR(-20110, 'RF-08: El hito especificado no existe.');
    END IF;
    -- Sin COMMIT: el llamador controla la transaccion completa.
EXCEPTION
    WHEN OTHERS THEN ROLLBACK;
    RAISE;
END sp_actualizar_hito;
/

-- 4. Ajustar parametros de un punto de anclaje RA (RF-09)
CREATE OR REPLACE PROCEDURE sp_actualizar_anclaje (
    p_idAnclaje           IN PuntoAnclaje.idAnclaje%TYPE,
    p_escalaVisualizacion IN PuntoAnclaje.escalaVisualizacion%TYPE DEFAULT NULL,
    p_rotacion            IN PuntoAnclaje.rotacion%TYPE DEFAULT NULL,
    p_azimut              IN PuntoAnclaje.azimut%TYPE DEFAULT NULL,
    p_inclinacion         IN PuntoAnclaje.inclinacion%TYPE DEFAULT NULL,
    p_radio               IN PuntoAnclaje.radio%TYPE DEFAULT NULL,
    p_codRecurso3D        IN PuntoAnclaje.codRecurso3D%TYPE DEFAULT NULL
) AS
BEGIN
    UPDATE PuntoAnclaje
        SET escalaVisualizacion = NVL(p_escalaVisualizacion, escalaVisualizacion),
            rotacion            = NVL(p_rotacion, rotacion),
            azimut              = NVL(p_azimut, azimut),
            inclinacion         = NVL(p_inclinacion, inclinacion),
            radio               = NVL(p_radio, radio),
            codRecurso3D        = NVL(p_codRecurso3D, codRecurso3D)
    WHERE idAnclaje = p_idAnclaje;
    IF SQL%ROWCOUNT = 0 THEN
        RAISE_APPLICATION_ERROR(-20111, 'RF-09: El punto de anclaje RA especificado no existe.');
    END IF;
    COMMIT;
EXCEPTION
    WHEN OTHERS THEN ROLLBACK;
    RAISE;
END sp_actualizar_anclaje;
/

-- 5. Eliminar o dar de baja un hito respetando politica de rutas (RF-10)
-- Si esta en rutas (SeConformaPor), realiza baja logica ('cerrado permanentemente').
-- Si no pertenece a ninguna ruta, lo elimina fisicamente.
CREATE OR REPLACE PROCEDURE sp_eliminar_o_baja_hito (
    p_nombreH IN Hito.nombreH%TYPE,
    p_nombreP IN Hito.nombreP%TYPE,
    p_nombreM IN Hito.nombreM%TYPE,
    p_nombreE IN Hito.nombreE%TYPE
) AS
    CURSOR c_rutas_hito IS
        SELECT nombreR
        FROM SeConformaPor
        WHERE nombreH = p_nombreH
          AND nombreP = p_nombreP
          AND nombreMH = p_nombreM
          AND nombreEH = p_nombreE;

    v_nombreR  SeConformaPor.nombreR%TYPE;
    v_en_rutas NUMBER := 0;
BEGIN
    OPEN c_rutas_hito;
    LOOP
        FETCH c_rutas_hito INTO v_nombreR;
        EXIT WHEN c_rutas_hito%NOTFOUND;
        v_en_rutas := v_en_rutas + 1;
    END LOOP;
    CLOSE c_rutas_hito;

    IF v_en_rutas > 0 THEN
        UPDATE Hito
            SET estadoOperativo = 'cerrado permanentemente'
        WHERE nombreH = p_nombreH
          AND nombreP = p_nombreP
          AND nombreM = p_nombreM
          AND nombreE = p_nombreE;
    ELSE
        DELETE FROM Hito
        WHERE nombreH = p_nombreH
          AND nombreP = p_nombreP
          AND nombreM = p_nombreM
          AND nombreE = p_nombreE;
    END IF;

    IF SQL%ROWCOUNT = 0 THEN
        RAISE_APPLICATION_ERROR(-20112, 'RF-10: El hito especificado no existe.');
    END IF;

    COMMIT;
EXCEPTION
    WHEN OTHERS THEN
        IF c_rutas_hito%ISOPEN THEN
            CLOSE c_rutas_hito;
        END IF;
        ROLLBACK;
        RAISE;
END sp_eliminar_o_baja_hito;
/