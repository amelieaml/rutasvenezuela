-- =====================================================================
-- RutasVenezuela - MODULO 1: Hitos
-- Responsable: Juan Gonzalez
-- Script 2: TRIGGERS
-- =====================================================================

-- 1. Trigger compuesto (COMPOUND TRIGGER) en PERTENECE
-- Garantiza la Regla 9 del Esquema Logico: todo hito debe pertenecer
-- al menos a una categoria (1,n). Impide borrar la ultima categoria
-- de un hito que sigue existiendo en la tabla HITO.
CREATE OR REPLACE TRIGGER trg_pertenece_min_categoria
FOR DELETE ON Pertenece
COMPOUND TRIGGER
    TYPE t_hito_rec IS RECORD (
        nombreH Pertenece.nombreH%TYPE,
        nombreP Pertenece.nombreP%TYPE,
        nombreM Pertenece.nombreM%TYPE,
        nombreE Pertenece.nombreE%TYPE
    );
    TYPE t_hitos_tab IS TABLE OF t_hito_rec INDEX BY PLS_INTEGER;
    g_hitos t_hitos_tab;
    g_idx   PLS_INTEGER := 0;
    AFTER EACH ROW IS
    BEGIN
        g_idx := g_idx + 1;
        g_hitos(g_idx).nombreH := :OLD.nombreH;
        g_hitos(g_idx).nombreP := :OLD.nombreP;
        g_hitos(g_idx).nombreM := :OLD.nombreM;
        g_hitos(g_idx).nombreE := :OLD.nombreE;
    END AFTER EACH ROW;
    AFTER STATEMENT IS
        v_existe_hito NUMBER;
        v_cant_cats   NUMBER;
    BEGIN
        FOR i IN 1 .. g_idx LOOP
            -- Verificamos si el hito aun existe (si se borro el hito por CASCADE, se permite)
            SELECT COUNT(*) INTO v_existe_hito
            FROM Hito
            WHERE nombreH = g_hitos(i).nombreH
                AND nombreP = g_hitos(i).nombreP
                AND nombreM = g_hitos(i).nombreM
                AND nombreE = g_hitos(i).nombreE;
            IF v_existe_hito > 0 THEN
                SELECT COUNT(*) INTO v_cant_cats
                FROM Pertenece
                WHERE nombreH = g_hitos(i).nombreH
                    AND nombreP = g_hitos(i).nombreP
                    AND nombreM = g_hitos(i).nombreM
                    AND nombreE = g_hitos(i).nombreE;
                IF v_cant_cats = 0 THEN
                    RAISE_APPLICATION_ERROR(
                        -20101,
                        'Regla 9: El hito "' || g_hitos(i).nombreH || '" debe mantener al menos una categoria asignada.'
                    );
                END IF;
            END IF;
        END LOOP;
    END AFTER STATEMENT;
END trg_pertenece_min_categoria;
/

-- 2. Trigger compuesto en PARROQUIA
-- Garantiza la Regla 6 del Esquema Logico: todo municipio debe tener
-- al menos una parroquia (1,n) mientras exista.
CREATE OR REPLACE TRIGGER trg_parroquia_min_municipio
FOR DELETE ON Parroquia
COMPOUND TRIGGER
    TYPE t_mun_rec IS RECORD (
        nombreM Parroquia.nombreM%TYPE,
        nombreE Parroquia.nombreE%TYPE
    );
    TYPE t_mun_tab IS TABLE OF t_mun_rec INDEX BY PLS_INTEGER;
    g_muns t_mun_tab;
    g_idx  PLS_INTEGER := 0;
    AFTER EACH ROW IS
    BEGIN
        g_idx := g_idx + 1;
        g_muns(g_idx).nombreM := :OLD.nombreM;
        g_muns(g_idx).nombreE := :OLD.nombreE;
    END AFTER EACH ROW;
    AFTER STATEMENT IS
        v_existe_mun NUMBER;
        v_cant_parr  NUMBER;
    BEGIN
        FOR i IN 1 .. g_idx LOOP
            SELECT COUNT(*) 
                INTO v_existe_mun
            FROM Municipio
            WHERE nombreM = g_muns(i).nombreM
                AND nombreE = g_muns(i).nombreE;
            IF v_existe_mun > 0 THEN
                SELECT COUNT(*) 
                    INTO v_cant_parr
                FROM Parroquia
                WHERE nombreM = g_muns(i).nombreM
                    AND nombreE = g_muns(i).nombreE;
                IF v_cant_parr = 0 THEN
                    RAISE_APPLICATION_ERROR(
                        -20102,
                        'Regla 6: El municipio "' || g_muns(i).nombreM || '" (' || g_muns(i).nombreE || ') debe tener al menos una parroquia.'
                    );
                END IF;
            END IF;
        END LOOP;
    END AFTER STATEMENT;
END trg_parroquia_min_municipio;
/

-- 3. Trigger compuesto en MUNICIPIO
-- Garantiza la Regla 5 del Esquema Logico: todo estado debe tener
-- al menos un municipio (1,n) mientras exista.
CREATE OR REPLACE TRIGGER trg_municipio_min_estado
FOR DELETE ON Municipio
COMPOUND TRIGGER
    TYPE t_est_tab IS TABLE OF Municipio.nombreE%TYPE INDEX BY PLS_INTEGER;
    g_ests t_est_tab;
    g_idx  PLS_INTEGER := 0;
    AFTER EACH ROW IS
    BEGIN
        g_idx := g_idx + 1;
        g_ests(g_idx) := :OLD.nombreE;
    END AFTER EACH ROW;
    AFTER STATEMENT IS
        v_existe_est NUMBER;
        v_cant_mun   NUMBER;
    BEGIN
        FOR i IN 1 .. g_idx LOOP
            SELECT COUNT(*) 
                INTO v_existe_est
            FROM Estado
            WHERE nombreE = g_ests(i);
            IF v_existe_est > 0 THEN
                SELECT COUNT(*) 
                    INTO v_cant_mun
                FROM Municipio
                WHERE nombreE = g_ests(i);
                IF v_cant_mun = 0 THEN
                    RAISE_APPLICATION_ERROR(
                        -20103,
                        'Regla 5: El estado "' || g_ests(i) || '" debe tener al menos un municipio registrado.'
                    );
                END IF;
            END IF;
        END LOOP;
    END AFTER STATEMENT;
END trg_municipio_min_estado;
/

-- 4. Trigger de politica de eliminacion de Hito (RF-10)
-- Si el hito esta asociado a alguna ruta en SeConformaPor, impide su
-- eliminacion fisica y exige darlo de baja logica ('cerrado permanentemente').
CREATE OR REPLACE TRIGGER trg_hito_politica_borrado
BEFORE DELETE ON Hito
FOR EACH ROW
DECLARE
    v_en_rutas NUMBER := 0;
BEGIN
    SELECT COUNT(*)
        INTO v_en_rutas
    FROM SeConformaPor
    WHERE nombreH = :OLD.nombreH
        AND nombreP = :OLD.nombreP
        AND nombreMH = :OLD.nombreM
        AND nombreEH = :OLD.nombreE;
    IF v_en_rutas > 0 THEN
        RAISE_APPLICATION_ERROR(
            -20104,
            'RF-10: No se puede eliminar el hito "' || :OLD.nombreH || '" porque pertenece a ' ||
            v_en_rutas || ' ruta(s). Debe darse de baja cambiando su estadoOperativo a "cerrado permanentemente".'
        );
    END IF;
END trg_hito_politica_borrado;
/

-- 5. Trigger de validacion al registrar PuntoAnclaje (RF-04)
-- Impide asociar nuevos recursos de realidad aumentada a un hito que
-- ya fue cerrado permanentemente.
CREATE OR REPLACE TRIGGER trg_anclaje_hito_activo
BEFORE INSERT OR UPDATE OF nombreH, nombreP, nombreM, nombreE ON PuntoAnclaje
FOR EACH ROW
DECLARE
    v_estado Hito.estadoOperativo%TYPE;
BEGIN
    SELECT estadoOperativo
        INTO v_estado
    FROM Hito
    WHERE nombreH = :NEW.nombreH
        AND nombreP = :NEW.nombreP
        AND nombreM = :NEW.nombreM
        AND nombreE = :NEW.nombreE;
    IF v_estado = 'cerrado permanentemente' THEN
        RAISE_APPLICATION_ERROR(
            -20105,
            'RF-04: No se puede asignar un punto de anclaje RA al hito "' || :NEW.nombreH ||
            '" porque su estado operativo es cerrado permanentemente.'
        );
    END IF;
END trg_anclaje_hito_activo;
/

-- 6. Trigger compuesto en ESSEDEDE
-- Garantiza la Regla 8 del Esquema Logico: todo evento debe tener al
-- menos un hito como sede (1,n). Impide borrar la ultima sede de un
-- evento que sigue existiendo en la tabla Evento.
CREATE OR REPLACE TRIGGER trg_essede_min_hito
FOR DELETE ON esSedeDe
COMPOUND TRIGGER
    TYPE t_evento_tab IS TABLE OF esSedeDe.idE%TYPE INDEX BY PLS_INTEGER;
    g_eventos t_evento_tab;
    g_idx     PLS_INTEGER := 0;
    AFTER EACH ROW IS
    BEGIN
        g_idx := g_idx + 1;
        g_eventos(g_idx) := :OLD.idE;
    END AFTER EACH ROW;
    AFTER STATEMENT IS
        v_existe_evento NUMBER;
        v_cant_sedes    NUMBER;
    BEGIN
        FOR i IN 1 .. g_idx LOOP
            -- Si el evento se borro por CASCADE, se permite.
            SELECT COUNT(*) INTO v_existe_evento
            FROM Evento
            WHERE idE = g_eventos(i);
            IF v_existe_evento > 0 THEN
                SELECT COUNT(*) INTO v_cant_sedes
                FROM esSedeDe
                WHERE idE = g_eventos(i);
                IF v_cant_sedes = 0 THEN
                    RAISE_APPLICATION_ERROR(
                        -20113,
                        'Regla 8: El evento con id ' || g_eventos(i) ||
                        ' debe mantener al menos un hito como sede.'
                    );
                END IF;
            END IF;
        END LOOP;
    END AFTER STATEMENT;
END trg_essede_min_hito;
/

-- 7. Un hito con libreAcceso = 'S' no puede tener horarios asociados
CREATE OR REPLACE TRIGGER trg_horario_solo_no_libre
BEFORE INSERT OR UPDATE ON Horario
FOR EACH ROW
DECLARE
    v_libre Hito.libreAcceso%TYPE;
BEGIN
    SELECT libreAcceso INTO v_libre
    FROM Hito
    WHERE nombreH = :NEW.nombreH
      AND nombreP = :NEW.nombreP
      AND nombreM = :NEW.nombreM
      AND nombreE = :NEW.nombreE;
    IF v_libre = 'S' THEN
        RAISE_APPLICATION_ERROR(-20106,
            'Un hito de libre acceso no debe tener horarios registrados.');
    END IF;
END;
/

-- 8. Un hito con libreAcceso = 'N' debe tener al menos un horario asociado
CREATE OR REPLACE TRIGGER trg_horario_min_no_libre
AFTER DELETE ON Horario
DECLARE
    v_sin_horario NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_sin_horario
    FROM Hito h
    WHERE h.libreAcceso = 'N'
      AND NOT EXISTS (
          SELECT 1
          FROM Horario ho
          WHERE ho.nombreH = h.nombreH
            AND ho.nombreP = h.nombreP
            AND ho.nombreM = h.nombreM
            AND ho.nombreE = h.nombreE
      );

    IF v_sin_horario > 0 THEN
        RAISE_APPLICATION_ERROR(-20107,
            'Todo hito que no es de libre acceso debe mantener al menos un horario.');
    END IF;
END;
/