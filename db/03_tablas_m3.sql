CREATE TABLE Usuario (
    id         NUMBER        NOT NULL,
    contrasena VARCHAR2(100) NOT NULL,
    CONSTRAINT pk_usuario PRIMARY KEY (id)
);

CREATE TABLE Institucion (
    rifI      VARCHAR2(15)  NOT NULL,
    denomOf   VARCHAR2(150) NOT NULL,
    idUsuario NUMBER        NOT NULL,
    CONSTRAINT pk_institucion PRIMARY KEY (rifI),
    CONSTRAINT uq_inst_denom UNIQUE (denomOf),
    CONSTRAINT fk_inst_usuario FOREIGN KEY (idUsuario) REFERENCES Usuario (id)
);

CREATE TABLE Visitante (
    docIdentidad VARCHAR2(20)  NOT NULL,
    nombres      VARCHAR2(100) NOT NULL,
    apellidos    VARCHAR2(100) NOT NULL,
    idUsuario    NUMBER        NOT NULL,
    CONSTRAINT pk_visitante PRIMARY KEY (docIdentidad),
    CONSTRAINT fk_vis_usuario FOREIGN KEY (idUsuario) REFERENCES Usuario (id)
);

CREATE TABLE Guia (
    codLicencia VARCHAR2(30) NOT NULL,
    nroRegistro VARCHAR2(30) NOT NULL,
    tarifa      NUMBER(10,2) NOT NULL,
    idUsuario   NUMBER       NOT NULL,
    CONSTRAINT pk_guia PRIMARY KEY (codLicencia, nroRegistro),
    CONSTRAINT fk_guia_usuario FOREIGN KEY (idUsuario) REFERENCES Usuario (id),
    CONSTRAINT ck_guia_tarifa CHECK (tarifa >= 0)
);