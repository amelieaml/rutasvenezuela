CREATE TABLE Estado (
    nombreE VARCHAR2(100) NOT NULL,
    CONSTRAINT pk_estado PRIMARY KEY (nombreE)
);

CREATE TABLE Municipio (
    nombreM VARCHAR2(100) NOT NULL,
    nombreE VARCHAR2(100) NOT NULL,
    CONSTRAINT pk_municipio PRIMARY KEY (nombreM, nombreE),
    CONSTRAINT fk_municipio_estado FOREIGN KEY (nombreE) REFERENCES Estado (nombreE)
);

CREATE TABLE Parroquia (
    nombreP VARCHAR2(100) NOT NULL,
    nombreM VARCHAR2(100) NOT NULL,
    nombreE VARCHAR2(100) NOT NULL,
    CONSTRAINT pk_parroquia PRIMARY KEY (nombreP, nombreM, nombreE),
    CONSTRAINT fk_parroquia_municipio FOREIGN KEY (nombreM, nombreE)
        REFERENCES Municipio (nombreM, nombreE)
);

CREATE TABLE Hito (
    nombreH         VARCHAR2(100) NOT NULL,
    nombreP         VARCHAR2(100) NOT NULL,
    nombreM         VARCHAR2(100) NOT NULL,
    nombreE         VARCHAR2(100) NOT NULL,
    estadoOperativo VARCHAR2(40)  NOT NULL,
    libreAcceso     CHAR(1)       NOT NULL,
    latitud         NUMBER(8,6)   NOT NULL,
    longitud        NUMBER(9,6)   NOT NULL,
    elevacion       NUMBER(7,2),
    CONSTRAINT pk_hito PRIMARY KEY (nombreH, nombreP, nombreM, nombreE),
    CONSTRAINT fk_hito_parroquia FOREIGN KEY (nombreP, nombreM, nombreE)
        REFERENCES Parroquia (nombreP, nombreM, nombreE),
    CONSTRAINT ck_hito_latitud CHECK (latitud BETWEEN -90 AND 90),
    CONSTRAINT ck_hito_longitud CHECK (longitud BETWEEN -180 AND 180)
);