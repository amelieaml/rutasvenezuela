-- =========================================================================
-- RutasVenezuela - MODULO 3: Actores, Experiencia, Credencial y Evaluación
-- Responsable: Marcello Fasano
-- Script 2: TRIGGERS
-- =========================================================================

-- 1. RESTRICCIÓN 1 (Disyunción de Usuario):
-- Impide que un mismo idUsuario pertenezca a más de un rol (Visitante, Guia, Comercio, Institucion).
CREATE OR REPLACE TRIGGER trg_visitante_disjunto
BEFORE INSERT OR UPDATE OF idUsuario ON Visitante
FOR EACH ROW
DECLARE
    v_existe NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_existe FROM (
        SELECT idUsuario FROM Guia        WHERE idUsuario = :NEW.idUsuario
        UNION ALL
        SELECT idUsuario FROM Comercio    WHERE idUsuario = :NEW.idUsuario
        UNION ALL
        SELECT idUsuario FROM Institucion WHERE idUsuario = :NEW.idUsuario
    );
    IF v_existe > 0 THEN
        RAISE_APPLICATION_ERROR(-20040, 'El idUsuario ya está asignado a otro tipo de actor');
    END IF;
END;
/

CREATE OR REPLACE TRIGGER trg_guia_disjunto
BEFORE INSERT OR UPDATE OF idUsuario ON Guia
FOR EACH ROW
DECLARE
    v_existe NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_existe FROM (
        SELECT idUsuario FROM Visitante   WHERE idUsuario = :NEW.idUsuario
        UNION ALL
        SELECT idUsuario FROM Comercio    WHERE idUsuario = :NEW.idUsuario
        UNION ALL
        SELECT idUsuario FROM Institucion WHERE idUsuario = :NEW.idUsuario
    );
    IF v_existe > 0 THEN
        RAISE_APPLICATION_ERROR(-20041, 'El idUsuario ya está asignado a otro tipo de actor');
    END IF;
END;
/

CREATE OR REPLACE TRIGGER trg_comercio_disjunto
BEFORE INSERT OR UPDATE OF idUsuario ON Comercio
FOR EACH ROW
DECLARE
    v_existe NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_existe FROM (
        SELECT idUsuario FROM Visitante   WHERE idUsuario = :NEW.idUsuario
        UNION ALL
        SELECT idUsuario FROM Guia        WHERE idUsuario = :NEW.idUsuario
        UNION ALL
        SELECT idUsuario FROM Institucion WHERE idUsuario = :NEW.idUsuario
    );
    IF v_existe > 0 THEN
        RAISE_APPLICATION_ERROR(-20042, 'El idUsuario ya está asignado a otro tipo de actor');
    END IF;
END;
/

CREATE OR REPLACE TRIGGER trg_institucion_disjunto
BEFORE INSERT OR UPDATE OF idUsuario ON Institucion
FOR EACH ROW
DECLARE
    v_existe NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_existe FROM (
        SELECT idUsuario FROM Visitante WHERE idUsuario = :NEW.idUsuario
        UNION ALL
        SELECT idUsuario FROM Guia      WHERE idUsuario = :NEW.idUsuario
        UNION ALL
        SELECT idUsuario FROM Comercio  WHERE idUsuario = :NEW.idUsuario
    );
    IF v_existe > 0 THEN
        RAISE_APPLICATION_ERROR(-20043, 'El idUsuario ya está asignado a otro tipo de actor');
    END IF;
END;
/

-- 2. RESTRICCIÓN ERE (Evaluaciones verificadas):
-- Garantiza que el visitante haya completado la ruta o visitado el hito incluso en INSERT/UPDATE directos.
CREATE OR REPLACE TRIGGER trg_evaluacion_verificada
BEFORE INSERT OR UPDATE ON Evaluacion
FOR EACH ROW
DECLARE
    v_cuenta NUMBER;
BEGIN
    IF :NEW.nombreR IS NOT NULL THEN
        SELECT COUNT(*) INTO v_cuenta
          FROM Recorrido
         WHERE docIdentidadVis = :NEW.docIdentidadVis 
           AND nombreR = :NEW.nombreR AND nombreM = :NEW.nombreM AND nombreE = :NEW.nombreE
           AND completado = 'S';
        IF v_cuenta = 0 THEN
            RAISE_APPLICATION_ERROR(-20044, 'No puede evaluar una ruta sin recorrido completado');
        END IF;
    END IF;

    IF :NEW.nombreH IS NOT NULL THEN
        SELECT COUNT(*) INTO v_cuenta
          FROM pasaPor
         WHERE docIdentidad = :NEW.docIdentidad
           AND nombreH = :NEW.nombreH AND nombreP = :NEW.nombreP
           AND nombreMH = :NEW.nombreMH AND nombreEH = :NEW.nombreEH;
        IF v_cuenta = 0 THEN
            RAISE_APPLICATION_ERROR(-20045, 'No puede evaluar un hito que no ha visitado');
        END IF;
    END IF;

    :NEW.verificacion := 1;
END;
/

-- 3. RESTRICCIÓN ERE (CredencialAcceso):
-- Impide re-canjear o reactivar credenciales ya cerradas, y valida el horario del hito si libreAcceso = 0.
CREATE OR REPLACE TRIGGER trg_credencial_reglas
BEFORE INSERT OR UPDATE ON CredencialAcceso
FOR EACH ROW
DECLARE
    v_libre Hito.libreAcceso%TYPE;
    v_dia   VARCHAR2(15);
    v_cnt   NUMBER;
BEGIN
    IF UPDATING('estado') AND :OLD.estado IN ('canjeado', 'cancelado', 'vencido') THEN
        RAISE_APPLICATION_ERROR(-20046, 'No se puede cambiar el estado de una credencial en estado ' || :OLD.estado);
    END IF;

    IF :NEW.estado = 'canjeado' AND :NEW.nombreH IS NOT NULL THEN
        SELECT libreAcceso INTO v_libre
          FROM Hito
         WHERE nombreH = :NEW.nombreH AND nombreP = :NEW.nombreP
           AND nombreM = :NEW.nombreMH AND nombreE = :NEW.nombreEH;

        IF v_libre = 'N' THEN
            v_dia := CASE TO_CHAR(:NEW.fecha, 'DY', 'NLS_DATE_LANGUAGE=ENGLISH')
                         WHEN 'MON' THEN 'Lunes' WHEN 'TUE' THEN 'Martes' WHEN 'WED' THEN 'Miercoles'
                         WHEN 'THU' THEN 'Jueves' WHEN 'FRI' THEN 'Viernes' WHEN 'SAT' THEN 'Sabado' ELSE 'Domingo'
                     END;
            SELECT COUNT(*) INTO v_cnt
              FROM Horario
             WHERE nombreH = :NEW.nombreH AND nombreP = :NEW.nombreP
               AND nombreM = :NEW.nombreMH AND nombreE = :NEW.nombreEH
               AND dia = v_dia
               AND :NEW.hora BETWEEN horaApertura AND horaCierre;

            IF v_cnt = 0 THEN
                RAISE_APPLICATION_ERROR(-20047, 'La credencial está fuera del horario autorizado del hito');
            END IF;
        END IF;
    END IF;
END;
/

-- 4. RESTRICCIÓN ERE (Canje de Experiencias - Vigencia y Cupo Máximo):
-- Se usa COMPOUND TRIGGER para contar filas en "canjea" sin provocar error de tabla mutante (ORA-04091).
CREATE OR REPLACE TRIGGER trg_canjea_cupo_vigencia
FOR INSERT ON canjea
COMPOUND TRIGGER
    TYPE t_exp_rec IS RECORD (titulo Experiencia.titulo%TYPE, fechaAct DATE);
    TYPE t_exp_tab IS TABLE OF t_exp_rec INDEX BY PLS_INTEGER;
    v_lista t_exp_tab;
    v_idx   PLS_INTEGER;

    BEFORE EACH ROW IS
        v_ini DATE;
        v_fin DATE;
    BEGIN
        SELECT fechaActivacion, fechaVencimiento INTO v_ini, v_fin
          FROM Experiencia
         WHERE titulo = :NEW.titulo AND fechaActivacion = :NEW.fechaActivacion;

        IF TRUNC(SYSDATE) NOT BETWEEN TRUNC(v_ini) AND TRUNC(v_fin) THEN
            RAISE_APPLICATION_ERROR(-20048, 'La experiencia no está vigente para canje');
        END IF;

        v_idx := v_lista.COUNT + 1;
        v_lista(v_idx).titulo   := :NEW.titulo;
        v_lista(v_idx).fechaAct := :NEW.fechaActivacion;
    END BEFORE EACH ROW;

    AFTER STATEMENT IS
        v_cupo   NUMBER;
        v_usados NUMBER;
    BEGIN
        FOR i IN 1 .. v_lista.COUNT LOOP
            SELECT cupoMaxParticipantes INTO v_cupo
              FROM Experiencia
             WHERE titulo = v_lista(i).titulo AND fechaActivacion = v_lista(i).fechaAct;

            SELECT COUNT(*) INTO v_usados
              FROM canjea
             WHERE titulo = v_lista(i).titulo AND fechaActivacion = v_lista(i).fechaAct;

            IF v_usados > v_cupo THEN
                RAISE_APPLICATION_ERROR(-20049, 'Se superó el cupo máximo de participantes de la experiencia');
            END IF;
        END LOOP;
    END AFTER STATEMENT;
END;
/