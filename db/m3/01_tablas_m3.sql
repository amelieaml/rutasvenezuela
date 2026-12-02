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
    CONSTRAINT pk_institucion PRIMARY KEY (rifI),
    CONSTRAINT uq_inst_denom UNIQUE (denomOf),
    CONSTRAINT fk_inst_usuario FOREIGN KEY (idUsuario) REFERENCES Usuario (id)
);

CREATE TABLE Visitante (
    docIdentidad VARCHAR2(20)  NOT NULL,
    nombres      VARCHAR2(100) NOT NULL,
    apellidos    VARCHAR2(100) NOT NULL,
    idUsuario    NUMBER        NOT NULL,
    tlfEmergencia VARCHAR2(20),
    gSanguineo   VARCHAR2(5),
    paisOrigen    VARCHAR2(50),
    idiomaNativo VARCHAR2(50),
    CONSTRAINT pk_visitante PRIMARY KEY (docIdentidad),
    CONSTRAINT fk_vis_usuario FOREIGN KEY (idUsuario) REFERENCES Usuario (id)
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
    CONSTRAINT ck_guia_anos CHECK (anosTrayectoria >= 0)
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
    CONSTRAINT ck_comercio_aforo CHECK (aforo > 0)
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

CREATE TABLE Experiencia (
    titulo               VARCHAR2(150)  NOT NULL,
    fechaActivacion      DATE           NOT NULL,
    descripcion          VARCHAR2(500),
    fechaVencimiento     DATE           NOT NULL,
    precioTotal          NUMBER(10,2)   NOT NULL,
    descuento            NUMBER(5,2)    NOT NULL,
    cupoMaxParticipantes NUMBER(4)      NOT NULL,
    codPromocional       VARCHAR2(30)   NOT NULL,
    codLicencia          VARCHAR2(30)   NOT NULL,
    nroRegistro          VARCHAR2(30)   NOT NULL,
    rifJ                 VARCHAR2(15)   NOT NULL,
    nombreR              VARCHAR2(100)  NOT NULL,
    nombreM              VARCHAR2(100)  NOT NULL,
    nombreE              VARCHAR2(100)  NOT NULL,
    CONSTRAINT pk_experiencia PRIMARY KEY (titulo, fechaActivacion),
    CONSTRAINT fk_exp_guia FOREIGN KEY (codLicencia, nroRegistro)
        REFERENCES Guia (codLicencia, nroRegistro),
    CONSTRAINT fk_exp_comercio FOREIGN KEY (rifJ) REFERENCES Comercio (rifJ),
    CONSTRAINT fk_exp_ruta FOREIGN KEY (nombreR, nombreM, nombreE)
        REFERENCES Ruta (nombreR, nombreM, nombreE),
    CONSTRAINT ck_exp_fechas CHECK (fechaActivacion <= fechaVencimiento),
    CONSTRAINT ck_exp_precio CHECK (precioTotal >= 0),
    CONSTRAINT ck_exp_descuento CHECK (descuento BETWEEN 0 AND 100),
    CONSTRAINT ck_exp_cupo CHECK (cupoMaxParticipantes > 0)
);

CREATE TABLE incluye (
    titulo          VARCHAR2(150) NOT NULL,
    fechaActivacion DATE          NOT NULL,
    nombreH         VARCHAR2(100) NOT NULL,
    nombreP         VARCHAR2(100) NOT NULL,
    nombreMH        VARCHAR2(100) NOT NULL,
    nombreEH        VARCHAR2(100) NOT NULL,
    CONSTRAINT pk_incluye PRIMARY KEY (titulo, fechaActivacion, nombreH, nombreP, nombreMH, nombreEH),
    CONSTRAINT fk_incluye_exp FOREIGN KEY (titulo, fechaActivacion)
        REFERENCES Experiencia (titulo, fechaActivacion) ON DELETE CASCADE,
    CONSTRAINT fk_incluye_hito FOREIGN KEY (nombreH, nombreP, nombreMH, nombreEH)
        REFERENCES Hito (nombreH, nombreP, nombreM, nombreE)
);

CREATE TABLE canjea (
    docIdentidad    VARCHAR2(20)  NOT NULL,
    titulo          VARCHAR2(150) NOT NULL,
    fechaActivacion DATE          NOT NULL,
    CONSTRAINT pk_canjea PRIMARY KEY (docIdentidad, titulo, fechaActivacion),
    CONSTRAINT fk_canjea_visitante FOREIGN KEY (docIdentidad)
        REFERENCES Visitante (docIdentidad),
    CONSTRAINT fk_canjea_exp FOREIGN KEY (titulo, fechaActivacion)
        REFERENCES Experiencia (titulo, fechaActivacion)
);

CREATE TABLE CredencialAcceso (
    codCredencial     VARCHAR2(30)  NOT NULL,
    fecha             DATE          NOT NULL,
    hora              VARCHAR2(5)   NOT NULL,
    monto             NUMBER(10,2)  NOT NULL,
    estado            VARCHAR2(20)  NOT NULL,
    cantBeneficiarios NUMBER(3)     NOT NULL,
    docIdentidad      VARCHAR2(20)  NOT NULL,
    codLicencia       VARCHAR2(30),
    nroRegistro       VARCHAR2(30),
    rifJ              VARCHAR2(15),
    nombreH           VARCHAR2(100),
    nombreP           VARCHAR2(100),
    nombreMH          VARCHAR2(100),
    nombreEH          VARCHAR2(100),
    CONSTRAINT pk_credencial PRIMARY KEY (codCredencial),
    CONSTRAINT fk_cred_visitante FOREIGN KEY (docIdentidad)
        REFERENCES Visitante (docIdentidad),
    CONSTRAINT fk_cred_guia FOREIGN KEY (codLicencia, nroRegistro)
        REFERENCES Guia (codLicencia, nroRegistro),
    CONSTRAINT fk_cred_comercio FOREIGN KEY (rifJ) REFERENCES Comercio (rifJ),
    CONSTRAINT fk_cred_hito FOREIGN KEY (nombreH, nombreP, nombreMH, nombreEH)
        REFERENCES Hito (nombreH, nombreP, nombreM, nombreE),
    CONSTRAINT ck_cred_monto CHECK (monto >= 0),
    CONSTRAINT ck_cred_benef CHECK (cantBeneficiarios > 0),
    CONSTRAINT ck_cred_estado CHECK (estado IN ('Emitida', 'Canjeada', 'Cancelada')),
    CONSTRAINT ck_cred_guia_nulos CHECK (
        (codLicencia IS NULL AND nroRegistro IS NULL) OR
        (codLicencia IS NOT NULL AND nroRegistro IS NOT NULL)),
    CONSTRAINT ck_cred_hito_nulos CHECK (
        (nombreH IS NULL AND nombreP IS NULL AND nombreMH IS NULL AND nombreEH IS NULL) OR
        (nombreH IS NOT NULL AND nombreP IS NOT NULL AND nombreMH IS NOT NULL AND nombreEH IS NOT NULL))
);

CREATE TABLE Evaluacion (
    codResena       NUMBER         NOT NULL,
    calificacion    NUMBER(1)      NOT NULL,
    indiceSeguridad NUMBER(1)      NOT NULL,
    fechaEmision    DATE           NOT NULL,
    comentario      VARCHAR2(500),
    verificacion    NUMBER(1)      NOT NULL,
    docIdentidad    VARCHAR2(20)   NOT NULL,
    nombreR         VARCHAR2(100),
    nombreM         VARCHAR2(100),
    nombreE         VARCHAR2(100),
    nombreH         VARCHAR2(100),
    nombreP         VARCHAR2(100),
    nombreMH        VARCHAR2(100),
    nombreEH        VARCHAR2(100),
    CONSTRAINT pk_evaluacion PRIMARY KEY (codResena),
    CONSTRAINT fk_eval_visitante FOREIGN KEY (docIdentidad)
        REFERENCES Visitante (docIdentidad),
    CONSTRAINT fk_eval_ruta FOREIGN KEY (nombreR, nombreM, nombreE)
        REFERENCES Ruta (nombreR, nombreM, nombreE),
    CONSTRAINT fk_eval_hito FOREIGN KEY (nombreH, nombreP, nombreMH, nombreEH)
        REFERENCES Hito (nombreH, nombreP, nombreM, nombreE),
    CONSTRAINT ck_eval_calif CHECK (calificacion BETWEEN 1 AND 5),
    CONSTRAINT ck_eval_seg CHECK (indiceSeguridad BETWEEN 1 AND 5),
    CONSTRAINT ck_eval_verif CHECK (verificacion IN (0, 1)),
    CONSTRAINT ck_eval_ruta_nulos CHECK (
        (nombreR IS NULL AND nombreM IS NULL AND nombreE IS NULL) OR
        (nombreR IS NOT NULL AND nombreM IS NOT NULL AND nombreE IS NOT NULL)),
    CONSTRAINT ck_eval_hito_nulos CHECK (
        (nombreH IS NULL AND nombreP IS NULL AND nombreMH IS NULL AND nombreEH IS NULL) OR
        (nombreH IS NOT NULL AND nombreP IS NOT NULL AND nombreMH IS NOT NULL AND nombreEH IS NOT NULL))
);