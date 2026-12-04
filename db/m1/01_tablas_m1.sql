-- =====================================================================
-- RutasVenezuela - MODULO 1: Hitos
-- Responsable: Juan Gonzalez
-- Script 1: DROP y CREATE de tablas
-- =====================================================================

BEGIN
    FOR t IN (SELECT column_value AS nombre FROM TABLE(sys.odcivarchar2list(
                'ESSEDEDE', 'EVENTO',
                'PUNTOANCLAJE', 'PERTENECE', 'CATEGORIA',
                'HORARIO', 'HITO', 'PARROQUIA', 'MUNICIPIO', 'ESTADO'))) LOOP
    BEGIN
        EXECUTE IMMEDIATE 'DROP TABLE ' || t.nombre || ' CASCADE CONSTRAINTS PURGE';
    EXCEPTION
        WHEN OTHERS THEN
        IF SQLCODE != -942 THEN RAISE; END IF;  -- ORA-00942: tabla no existe
    END;
    END LOOP;
END;
/

CREATE TABLE Estado (
    nombreE VARCHAR2(100) NOT NULL,
    CONSTRAINT pk_estado 
        PRIMARY KEY (nombreE)
);

CREATE TABLE Municipio (
    nombreM VARCHAR2(100) NOT NULL,
    nombreE VARCHAR2(100) NOT NULL,
    CONSTRAINT pk_municipio 
        PRIMARY KEY (nombreM, nombreE),
    CONSTRAINT fk_municipio_estado 
        FOREIGN KEY (nombreE) 
        REFERENCES Estado (nombreE)
);

CREATE TABLE Parroquia (
    nombreP VARCHAR2(100) NOT NULL,
    nombreM VARCHAR2(100) NOT NULL,
    nombreE VARCHAR2(100) NOT NULL,
    CONSTRAINT pk_parroquia 
        PRIMARY KEY (nombreP, nombreM, nombreE),
    CONSTRAINT fk_parroquia_municipio 
        FOREIGN KEY (nombreM, nombreE)
        REFERENCES Municipio (nombreM, nombreE)
);

CREATE TABLE Hito (
    nombreH         VARCHAR2(100) NOT NULL,
    nombreP         VARCHAR2(100) NOT NULL,
    nombreM         VARCHAR2(100) NOT NULL,
    nombreE         VARCHAR2(100) NOT NULL,
    estadoOperativo VARCHAR2(40)  
        DEFAULT 'disponible' NOT NULL,
    libreAcceso     CHAR(1)       NOT NULL,
    latitud         NUMBER(8,6)   NOT NULL,
    longitud        NUMBER(9,6)   NOT NULL,
    elevacion       NUMBER(7,2),
    CONSTRAINT pk_hito 
        PRIMARY KEY (nombreH, nombreP, nombreM, nombreE),
    CONSTRAINT fk_hito_parroquia 
        FOREIGN KEY (nombreP, nombreM, nombreE)
        REFERENCES Parroquia (nombreP, nombreM, nombreE),
    CONSTRAINT dom_hito_estado 
        CHECK (
            estadoOperativo IN ('disponible', 'en restauracion', 'clausurado temporalmente', 'cerrado permanentemente')
        ),
    CONSTRAINT dom_hito_libre_acceso 
        CHECK (
            libreAcceso IN ('S', 'N')
        ),
    CONSTRAINT dom_hito_latitud 
        CHECK (
            latitud BETWEEN -90 
                AND 90
        ),
    CONSTRAINT dom_hito_longitud 
        CHECK (
            longitud BETWEEN -180 
                AND 180
        )
);

CREATE TABLE Horario (
    dia          VARCHAR2(15)  NOT NULL,
    horaApertura VARCHAR2(5)   NOT NULL,
    horaCierre   VARCHAR2(5)   NOT NULL,
    nombreH      VARCHAR2(100) NOT NULL,
    nombreP      VARCHAR2(100) NOT NULL,
    nombreM      VARCHAR2(100) NOT NULL,
    nombreE      VARCHAR2(100) NOT NULL,
    CONSTRAINT pk_horario 
        PRIMARY KEY (dia, nombreH, nombreP, nombreM, nombreE),
    CONSTRAINT fk_horario_hito 
        FOREIGN KEY (nombreH, nombreP, nombreM, nombreE)
        REFERENCES Hito (nombreH, nombreP, nombreM, nombreE) ON DELETE CASCADE,
    CONSTRAINT dom_horario_dia 
        CHECK (
            dia IN ('Lunes', 'Martes', 'Miercoles', 'Jueves', 'Viernes', 'Sabado', 'Domingo')
        ),
    CONSTRAINT dom_horario_apertura_fmt 
        CHECK (
            REGEXP_LIKE(horaApertura, '^([01][0-9]|2[0-3]):[0-5][0-9]$')
        ),
    CONSTRAINT dom_horario_cierre_fmt 
        CHECK (
            REGEXP_LIKE(horaCierre, '^([01][0-9]|2[0-3]):[0-5][0-9]$')
        ),
    CONSTRAINT exp_horario_horas 
        CHECK (horaApertura < horaCierre)
);

CREATE TABLE Evento (
    idE         NUMBER GENERATED ALWAYS AS IDENTITY,
    nombre      VARCHAR2(150) NOT NULL,
    descripcion VARCHAR2(500),
    fechaInicio DATE          NOT NULL,
    fechaFin    DATE,
    CONSTRAINT pk_evento 
        PRIMARY KEY (idE),
    CONSTRAINT ck_evento_fechas CHECK (fechaFin IS NULL OR fechaFin >= fechaInicio)
);

-- Evento <-> Hito (Regla 8: todo evento tiene al menos un hito como sede)
CREATE TABLE esSedeDe (
    idE     NUMBER        NOT NULL,
    nombreH VARCHAR2(100) NOT NULL,
    nombreP VARCHAR2(100) NOT NULL,
    nombreM VARCHAR2(100) NOT NULL,
    nombreE VARCHAR2(100) NOT NULL,
    CONSTRAINT pk_essede 
        PRIMARY KEY (idE, nombreH, nombreP, nombreM, nombreE),
    CONSTRAINT fk_essede_evento 
        FOREIGN KEY (idE)
        REFERENCES Evento (idE) ON DELETE CASCADE,
    CONSTRAINT fk_essede_hito 
        FOREIGN KEY (nombreH, nombreP, nombreM, nombreE)
        REFERENCES Hito (nombreH, nombreP, nombreM, nombreE) ON DELETE CASCADE
);

CREATE TABLE Categoria (
    nombreC VARCHAR2(60) NOT NULL,
    CONSTRAINT pk_categoria 
        PRIMARY KEY (nombreC)
);

CREATE TABLE Pertenece (
    nombreH VARCHAR2(100) NOT NULL,
    nombreP VARCHAR2(100) NOT NULL,
    nombreM VARCHAR2(100) NOT NULL,
    nombreE VARCHAR2(100) NOT NULL,
    nombreC VARCHAR2(60)  NOT NULL,
    CONSTRAINT pk_pertenece 
        PRIMARY KEY (nombreH, nombreP, nombreM, nombreE, nombreC),
    CONSTRAINT fk_pertenece_hito 
        FOREIGN KEY (nombreH, nombreP, nombreM, nombreE)
        REFERENCES Hito (nombreH, nombreP, nombreM, nombreE) 
        ON DELETE CASCADE,
    CONSTRAINT fk_pertenece_categoria 
        FOREIGN KEY (nombreC)
        REFERENCES Categoria (nombreC)
);

CREATE TABLE PuntoAnclaje (
    idAnclaje           NUMBER GENERATED ALWAYS AS IDENTITY,
    escalaVisualizacion NUMBER(6,2)   NOT NULL,
    rotacion            NUMBER(6,2)   NOT NULL,
    azimut              NUMBER(6,2)   NOT NULL,
    latitud             NUMBER(8,6)   NOT NULL,
    longitud            NUMBER(9,6)   NOT NULL,
    altitud             NUMBER(7,2)   NOT NULL,
    inclinacion         NUMBER(6,2)   NOT NULL,
    radio               NUMBER(8,2)   NOT NULL,
    codRecurso3D        VARCHAR2(50)  NOT NULL,
    nombreH             VARCHAR2(100) NOT NULL,
    nombreP             VARCHAR2(100) NOT NULL,
    nombreM             VARCHAR2(100) NOT NULL,
    nombreE             VARCHAR2(100) NOT NULL,
    CONSTRAINT pk_puntoanclaje 
        PRIMARY KEY (idAnclaje),
    CONSTRAINT fk_anclaje_hito 
        FOREIGN KEY (nombreH, nombreP, nombreM, nombreE)
        REFERENCES Hito (nombreH, nombreP, nombreM, nombreE) 
        ON DELETE CASCADE,
    CONSTRAINT dom_anclaje_escala      CHECK (escalaVisualizacion > 0),
    CONSTRAINT dom_anclaje_rotacion    CHECK (rotacion BETWEEN -180 AND 180),
    CONSTRAINT dom_anclaje_azimut      CHECK (azimut >= 0 AND azimut < 360),
    CONSTRAINT dom_anclaje_latitud     CHECK (latitud BETWEEN -90 AND 90),
    CONSTRAINT dom_anclaje_longitud    CHECK (longitud BETWEEN -180 AND 180),
    CONSTRAINT dom_anclaje_altitud     CHECK (altitud >= 0),
    CONSTRAINT dom_anclaje_inclinacion CHECK (inclinacion BETWEEN -90 AND 90),
    CONSTRAINT dom_anclaje_radio       CHECK (radio > 0)
);