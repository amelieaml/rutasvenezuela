-- =========================================================================
-- RutasVenezuela - MODULO 3: Actores, Experiencia, Credencial y Evaluación
-- Responsable: Marcello Fasano
-- Script 1a: DROP y CREATE de tablas (Actores)
-- =========================================================================

CREATE TABLE Usuario (
    id         NUMBER GENERATED ALWAYS AS IDENTITY,
    contrasena VARCHAR2(100) NOT NULL,
    CONSTRAINT pk_usuario PRIMARY KEY (id)
);

CREATE TABLE Institucion (
    rifI      VARCHAR2(15)  NOT NULL,
    denomOf   VARCHAR2(150) NOT NULL,
    idUsuario NUMBER        NOT NULL,
    nivelTerritorial VARCHAR2(50)  NOT NULL,
    decretoAP VARCHAR2(50)  NOT NULL,
    nomFuncionario VARCHAR2(100) NOT NULL,
    CONSTRAINT pk_institucion PRIMARY KEY (rifI),
    CONSTRAINT uq_inst_denom UNIQUE (denomOf),
    CONSTRAINT fk_inst_usuario FOREIGN KEY (idUsuario) REFERENCES Usuario (id),
    CONSTRAINT uq_institucion_usuario UNIQUE (idUsuario)
);

CREATE TABLE Visitante (
    docIdentidad  VARCHAR2(20)  NOT NULL,
    nombres       VARCHAR2(100) NOT NULL,
    apellidos     VARCHAR2(100) NOT NULL,
    idUsuario     NUMBER        NOT NULL,
    tlfEmergencia VARCHAR2(20),
    gSanguineo    VARCHAR2(5),
    paisOrigen    VARCHAR2(50),
    idiomaNativo  VARCHAR2(50),
    CONSTRAINT pk_visitante PRIMARY KEY (docIdentidad),
    CONSTRAINT fk_vis_usuario FOREIGN KEY (idUsuario) REFERENCES Usuario (id),
    CONSTRAINT uq_visitante_usuario UNIQUE (idUsuario),
    CONSTRAINT ck_vis_gsang CHECK (gSanguineo IN ('A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-'))
);

CREATE TABLE eAccesibilidad (
    docIdentidad VARCHAR2(20)  NOT NULL,
    valor        VARCHAR2(100) NOT NULL,
    CONSTRAINT pk_eaccesibilidad PRIMARY KEY (docIdentidad, valor),
    CONSTRAINT fk_eaccesibilidad_visitante FOREIGN KEY (docIdentidad)
        REFERENCES Visitante (docIdentidad) ON DELETE CASCADE
);

CREATE TABLE Guia (
    codLicencia     VARCHAR2(30)  NOT NULL,
    nroRegistro     VARCHAR2(30)  NOT NULL,
    acreditacion    VARCHAR2(100) NOT NULL,
    anosTrayectoria NUMBER(2)     NOT NULL,
    tarifa          NUMBER(10,2)  NOT NULL,
    zona            VARCHAR2(100) NOT NULL,
    idUsuario       NUMBER        NOT NULL,
    CONSTRAINT pk_guia PRIMARY KEY (codLicencia, nroRegistro),
    CONSTRAINT fk_guia_usuario FOREIGN KEY (idUsuario) REFERENCES Usuario (id),
    CONSTRAINT ck_guia_tarifa CHECK (tarifa >= 0),
    CONSTRAINT ck_guia_anos CHECK (anosTrayectoria >= 0),
    CONSTRAINT uq_guia_usuario UNIQUE (idUsuario)
);

CREATE TABLE Comercio (
    rifJ            VARCHAR2(15)  NOT NULL,
    razonSocial     VARCHAR2(150) NOT NULL,
    categoria       VARCHAR2(50)  NOT NULL,
    horario         VARCHAR2(100) NOT NULL,
    aforo           NUMBER(6)     NOT NULL,
    nroPSanitario   VARCHAR2(50)  NOT NULL,
    cuentaBancariaI VARCHAR2(30)  NOT NULL,
    idUsuario       NUMBER        NOT NULL,
    CONSTRAINT pk_comercio PRIMARY KEY (rifJ),
    CONSTRAINT uq_comercio_razon UNIQUE (razonSocial),
    CONSTRAINT fk_comercio_usuario FOREIGN KEY (idUsuario) REFERENCES Usuario (id),
    CONSTRAINT ck_comercio_aforo CHECK (aforo > 0),
    CONSTRAINT uq_comercio_usuario UNIQUE (idUsuario)
);

CREATE TABLE especialidades (
    codLicencia VARCHAR2(30)  NOT NULL,
    nroRegistro VARCHAR2(30)  NOT NULL,
    valor       VARCHAR2(100) NOT NULL,
    CONSTRAINT pk_especialidades PRIMARY KEY (codLicencia, nroRegistro, valor),
    CONSTRAINT fk_especialidades_guia FOREIGN KEY (codLicencia, nroRegistro)
        REFERENCES Guia (codLicencia, nroRegistro) ON DELETE CASCADE
);

CREATE TABLE idiomas (
    codLicencia VARCHAR2(30)  NOT NULL,
    nroRegistro VARCHAR2(30)  NOT NULL,
    valor       VARCHAR2(100) NOT NULL,
    CONSTRAINT pk_idiomas PRIMARY KEY (codLicencia, nroRegistro, valor),
    CONSTRAINT fk_idiomas_guia FOREIGN KEY (codLicencia, nroRegistro)
        REFERENCES Guia (codLicencia, nroRegistro) ON DELETE CASCADE
);