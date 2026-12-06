
-- ==================== ARCHIVO: 00_create_user.sql ====================

-- Autor: Amelie Moreno
-- Descripcion: crea el usuario de trabajo del proyecto (ejecutar con la conexion admin)

CREATE USER rutas IDENTIFIED BY "Admin2805"
  DEFAULT TABLESPACE users QUOTA UNLIMITED ON users;

GRANT CREATE SESSION, CREATE TABLE, CREATE VIEW, CREATE SEQUENCE,
      CREATE PROCEDURE, CREATE TRIGGER, CREATE ROLE TO rutas;

-- ==================== ARCHIVO: 01_tablas_m1.sql ====================

-- =====================================================================
-- RutasVenezuela - MODULO 1: Hitos, Territorio y Realidad Aumentada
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
        PRIMARY KEY (idE)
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
    CONSTRAINT dom_anclaje_escala 
        CHECK (
            escalaVisualizacion > 0
        ),
    CONSTRAINT dom_anclaje_radio 
        CHECK (
            radio > 0
        ),
    CONSTRAINT dom_anclaje_latitud 
        CHECK (
            latitud BETWEEN -90 
                AND 90
        ),
    CONSTRAINT dom_anclaje_longitud 
        CHECK (
            longitud BETWEEN -180 
                AND 180
        )
);

-- ==================== ARCHIVO: 01_tablas_m2.sql ====================

-- =====================================================================
-- RutasVenezuela - MODULO 2: Rutas, Vias, Paradas e Incidencias
-- Responsable: Amelie Moreno
-- Script 1: DROP y CREATE de tablas
-- =====================================================================

BEGIN
    FOR t IN (SELECT column_value AS nombre FROM TABLE(sys.odcivarchar2list(
                'INCIDENCIA', 'RECORRIDO', 'ADSCRIBE',
                'ESTRANSBORDODE', 'SEDESPLEGAEN', 'SECONFORMAPOR',
                'PREFTRANSPORTE', 'RUTADINAMICA', 'RUTAFIJA', 'RUTA',
                'ALLEGADAA', 'LOCALIZADAEN', 'EQUIPAMIENTO',
                'PARADATRANSPORTE', 'MODOS', 'VIA'))) LOOP
    BEGIN
        EXECUTE IMMEDIATE 'DROP TABLE ' || t.nombre || ' CASCADE CONSTRAINTS PURGE';
    EXCEPTION
        WHEN OTHERS THEN
        IF SQLCODE != -942 THEN RAISE; END IF;  -- ORA-00942: tabla no existe
    END;
    END LOOP;
END;
/

CREATE TABLE Via (
    idV               NUMBER GENERATED ALWAYS AS IDENTITY,
    nombre            VARCHAR2(100) NOT NULL,
    tipo              VARCHAR2(40)  NOT NULL,
    estadoOperativo   VARCHAR2(40)  DEFAULT 'operativa' NOT NULL,
    condicionTerreno  VARCHAR2(40)  NOT NULL,
    longitud          NUMBER(9,6)   NOT NULL,
    latitud           NUMBER(8,6)   NOT NULL,
    elevacion         NUMBER(7,2),
    CONSTRAINT pk_via PRIMARY KEY (idV),
    CONSTRAINT ck_via_estado CHECK (estadoOperativo IN
        ('operativa', 'cierre parcial', 'cierre total por mantenimiento')),
    CONSTRAINT ck_via_latitud CHECK (latitud BETWEEN -90 AND 90),
    CONSTRAINT ck_via_longitud CHECK (longitud BETWEEN -180 AND 180)
);

-- att multivaluado de Via
CREATE TABLE Modos (
    idV    NUMBER        NOT NULL,
    valor  VARCHAR2(40)  NOT NULL,
    CONSTRAINT pk_modos PRIMARY KEY (idV, valor),
    CONSTRAINT fk_modos_via FOREIGN KEY (idV)
        REFERENCES Via (idV) ON DELETE CASCADE
);

CREATE TABLE ParadaTransporte (
    codPT              VARCHAR2(20)  NOT NULL,
    nombrePT           VARCHAR2(100) NOT NULL,
    modalidad          VARCHAR2(40)  NOT NULL,
    tarifaBasica       NUMBER(10,2)  NOT NULL,
    nivelDiscapacidad  VARCHAR2(40)  NOT NULL,
    longitud           NUMBER(9,6)   NOT NULL,
    latitud            NUMBER(8,6)   NOT NULL,
    elevacion          NUMBER(7,2),
    estadoOperativo    VARCHAR2(30)  DEFAULT 'activa' NOT NULL,
    frecuencia         NUMBER(5)     NOT NULL, 
    capacidadAforo     NUMBER(6)     NOT NULL,
    apertura           VARCHAR2(5)   NOT NULL,
    cierre             VARCHAR2(5)   NOT NULL,
    CONSTRAINT pk_parada PRIMARY KEY (codPT),
    CONSTRAINT ck_parada_estado CHECK (estadoOperativo IN
        ('activa', 'en mantenimiento', 'fuera de servicio')),
    CONSTRAINT ck_parada_tarifa CHECK (tarifaBasica >= 0),
    CONSTRAINT ck_parada_frecuencia CHECK (frecuencia > 0),
    CONSTRAINT ck_parada_aforo CHECK (capacidadAforo > 0),
    CONSTRAINT ck_parada_latitud CHECK (latitud BETWEEN -90 AND 90),
    CONSTRAINT ck_parada_longitud CHECK (longitud BETWEEN -180 AND 180),
    CONSTRAINT ck_parada_apertura_fmt CHECK
        (REGEXP_LIKE(apertura, '^([01][0-9]|2[0-3]):[0-5][0-9]$')),
    CONSTRAINT ck_parada_cierre_fmt CHECK
        (REGEXP_LIKE(cierre, '^([01][0-9]|2[0-3]):[0-5][0-9]$')),
    CONSTRAINT ck_parada_horario CHECK (apertura < cierre)
);

-- att multivaluado de ParadaTransporte
CREATE TABLE Equipamiento (
    codPT  VARCHAR2(20)  NOT NULL,
    valor  VARCHAR2(60)  NOT NULL,
    CONSTRAINT pk_equipamiento PRIMARY KEY (codPT, valor),
    CONSTRAINT fk_equip_parada FOREIGN KEY (codPT)
        REFERENCES ParadaTransporte (codPT) ON DELETE CASCADE
);

-- Parada <-> Via
CREATE TABLE LocalizadaEn (
    codPT  VARCHAR2(20) NOT NULL,
    idV    NUMBER       NOT NULL,
    CONSTRAINT pk_localizadaen PRIMARY KEY (codPT, idV),
    CONSTRAINT fk_loc_parada FOREIGN KEY (codPT)
        REFERENCES ParadaTransporte (codPT) ON DELETE CASCADE,
    CONSTRAINT fk_loc_via FOREIGN KEY (idV)
        REFERENCES Via (idV)
);

-- Parada <-> Hito
CREATE TABLE AllegadaA (
    codPT    VARCHAR2(20)  NOT NULL,
    nombreH  VARCHAR2(100) NOT NULL,
    nombreP  VARCHAR2(100) NOT NULL,
    nombreMH VARCHAR2(100) NOT NULL,
    nombreEH VARCHAR2(100) NOT NULL,
    CONSTRAINT pk_allegadaa PRIMARY KEY (codPT, nombreH, nombreP, nombreMH, nombreEH),
    CONSTRAINT fk_all_parada FOREIGN KEY (codPT)
        REFERENCES ParadaTransporte (codPT) ON DELETE CASCADE,
    CONSTRAINT fk_all_hito FOREIGN KEY (nombreH, nombreP, nombreMH, nombreEH)
        REFERENCES Hito (nombreH, nombreP, nombreM, nombreE)
);

CREATE TABLE Ruta (
    nombreR          VARCHAR2(100) NOT NULL,
    nombreM          VARCHAR2(100) NOT NULL,
    nombreE          VARCHAR2(100) NOT NULL,
    duracion         NUMBER(6)     NOT NULL,
    mejorHoraInicio  VARCHAR2(5)   NOT NULL,
    nivelDificultad  VARCHAR2(10)  NOT NULL,
    CONSTRAINT pk_ruta PRIMARY KEY (nombreR, nombreM, nombreE),
    CONSTRAINT fk_ruta_municipio FOREIGN KEY (nombreM, nombreE)
        REFERENCES Municipio (nombreM, nombreE),
    CONSTRAINT ck_ruta_duracion CHECK (duracion > 0),
    CONSTRAINT ck_ruta_dificultad CHECK (nivelDificultad IN ('bajo', 'medio', 'alto')),
    CONSTRAINT ck_ruta_hora CHECK
        (REGEXP_LIKE(mejorHoraInicio, '^([01][0-9]|2[0-3]):[0-5][0-9]$'))
);

CREATE TABLE RutaFija (
    nombreR  VARCHAR2(100) NOT NULL,
    nombreM  VARCHAR2(100) NOT NULL,
    nombreE  VARCHAR2(100) NOT NULL,
    CONSTRAINT pk_rutafija PRIMARY KEY (nombreR, nombreM, nombreE),
    CONSTRAINT fk_rutafija_ruta FOREIGN KEY (nombreR, nombreM, nombreE)
        REFERENCES Ruta (nombreR, nombreM, nombreE) ON DELETE CASCADE
);

CREATE TABLE RutaDinamica (
    nombreR          VARCHAR2(100) NOT NULL,
    nombreM          VARCHAR2(100) NOT NULL,
    nombreE          VARCHAR2(100) NOT NULL,
    docIdentidadVis  VARCHAR2(20)  NOT NULL,
    CONSTRAINT pk_rutadinamica PRIMARY KEY (nombreR, nombreM, nombreE),
    CONSTRAINT fk_rutadin_ruta FOREIGN KEY (nombreR, nombreM, nombreE)
        REFERENCES Ruta (nombreR, nombreM, nombreE) ON DELETE CASCADE,
    CONSTRAINT fk_rutadin_visitante FOREIGN KEY (docIdentidadVis)
        REFERENCES Visitante (docIdentidad)
);

-- att multivaluado de RutaDinamica
CREATE TABLE PrefTransporte (
    nombreR  VARCHAR2(100) NOT NULL,
    nombreM  VARCHAR2(100) NOT NULL,
    nombreE  VARCHAR2(100) NOT NULL,
    valor    VARCHAR2(40)  NOT NULL,
    CONSTRAINT pk_preftransporte PRIMARY KEY (nombreR, nombreM, nombreE, valor),
    CONSTRAINT fk_pref_rutadin FOREIGN KEY (nombreR, nombreM, nombreE)
        REFERENCES RutaDinamica (nombreR, nombreM, nombreE) ON DELETE CASCADE
);

-- Ruta <-> Hito
CREATE TABLE SeConformaPor (
    nombreR   VARCHAR2(100) NOT NULL,
    nombreM   VARCHAR2(100) NOT NULL,
    nombreE   VARCHAR2(100) NOT NULL,
    nombreH   VARCHAR2(100) NOT NULL,
    nombreP   VARCHAR2(100) NOT NULL,
    nombreMH  VARCHAR2(100) NOT NULL,
    nombreEH  VARCHAR2(100) NOT NULL,
    orden     NUMBER(4)     NOT NULL,
    CONSTRAINT pk_seconformapor PRIMARY KEY
        (nombreR, nombreM, nombreE, nombreH, nombreP, nombreMH, nombreEH),
    CONSTRAINT uq_seconformapor_orden UNIQUE (nombreR, nombreM, nombreE, orden),
    CONSTRAINT fk_scp_ruta FOREIGN KEY (nombreR, nombreM, nombreE)
        REFERENCES Ruta (nombreR, nombreM, nombreE) ON DELETE CASCADE,
    CONSTRAINT fk_scp_hito FOREIGN KEY (nombreH, nombreP, nombreMH, nombreEH)
        REFERENCES Hito (nombreH, nombreP, nombreM, nombreE),
    CONSTRAINT ck_scp_orden CHECK (orden >= 1)
);

-- Ruta <-> Via
CREATE TABLE SeDesplegaEn (
    nombreR  VARCHAR2(100) NOT NULL,
    nombreM  VARCHAR2(100) NOT NULL,
    nombreE  VARCHAR2(100) NOT NULL,
    idV      NUMBER        NOT NULL,
    CONSTRAINT pk_sedespliegaen PRIMARY KEY (nombreR, nombreM, nombreE, idV),
    CONSTRAINT fk_sde_ruta FOREIGN KEY (nombreR, nombreM, nombreE)
        REFERENCES Ruta (nombreR, nombreM, nombreE) ON DELETE CASCADE,
    CONSTRAINT fk_sde_via FOREIGN KEY (idV)
        REFERENCES Via (idV)
);

-- Parada <-> Ruta
CREATE TABLE EsTransbordoDe (
    codPT    VARCHAR2(20)  NOT NULL,
    nombreR  VARCHAR2(100) NOT NULL,
    nombreM  VARCHAR2(100) NOT NULL,
    nombreE  VARCHAR2(100) NOT NULL,
    CONSTRAINT pk_estransbordode PRIMARY KEY (codPT, nombreR, nombreM, nombreE),
    CONSTRAINT fk_etd_parada FOREIGN KEY (codPT)
        REFERENCES ParadaTransporte (codPT),
    CONSTRAINT fk_etd_ruta FOREIGN KEY (nombreR, nombreM, nombreE)
        REFERENCES Ruta (nombreR, nombreM, nombreE) ON DELETE CASCADE
);

-- Guia <-> Ruta 
CREATE TABLE Adscribe (
    codLicencia  VARCHAR2(30)  NOT NULL,
    nroRegistro  VARCHAR2(30)  NOT NULL,
    nombreR      VARCHAR2(100) NOT NULL,
    nombreM      VARCHAR2(100) NOT NULL,
    nombreE      VARCHAR2(100) NOT NULL,
    CONSTRAINT pk_adscribe PRIMARY KEY
        (codLicencia, nroRegistro, nombreR, nombreM, nombreE),
    CONSTRAINT fk_adsc_guia FOREIGN KEY (codLicencia, nroRegistro)
        REFERENCES Guia (codLicencia, nroRegistro),
    CONSTRAINT fk_adsc_ruta FOREIGN KEY (nombreR, nombreM, nombreE)
        REFERENCES Ruta (nombreR, nombreM, nombreE) ON DELETE CASCADE
);

CREATE TABLE Recorrido (
    idR              NUMBER GENERATED ALWAYS AS IDENTITY,
    fechaInicio      DATE          NOT NULL,
    fechaFin         DATE,
    completado       CHAR(1)       DEFAULT 'N' NOT NULL,
    nombreR          VARCHAR2(100) NOT NULL,
    nombreM          VARCHAR2(100) NOT NULL,
    nombreE          VARCHAR2(100) NOT NULL,
    docIdentidadVis  VARCHAR2(20)  NOT NULL,
    CONSTRAINT pk_recorrido PRIMARY KEY (idR),
    CONSTRAINT fk_rec_ruta FOREIGN KEY (nombreR, nombreM, nombreE)
        REFERENCES Ruta (nombreR, nombreM, nombreE),
    CONSTRAINT fk_rec_visitante FOREIGN KEY (docIdentidadVis)
        REFERENCES Visitante (docIdentidad),
    CONSTRAINT ck_rec_completado CHECK (completado IN ('S', 'N')),
    CONSTRAINT ck_rec_fechas CHECK (fechaFin IS NULL OR fechaFin >= fechaInicio),
    CONSTRAINT ck_rec_completo_fin CHECK (completado = 'N' OR fechaFin IS NOT NULL)
);

-- Incidencia <-> Usuario, Incidencia <-> Via, Incidencia <-> Hito, Incidencia <-> Institucion
CREATE TABLE Incidencia (
    numReporte               NUMBER GENERATED ALWAYS AS IDENTITY,
    descripcion              VARCHAR2(500) NOT NULL,
    fechaDeteccion           DATE          NOT NULL,
    horaDeteccion            VARCHAR2(5)   NOT NULL,
    fechaEstimadaResolucion  DATE          NOT NULL,
    nivelSeveridad           VARCHAR2(10)  NOT NULL,
    estadoOperativo          VARCHAR2(15)  DEFAULT 'preliminar' NOT NULL,
    fechaVerificacion        DATE,
    rifICierra               VARCHAR2(15),
    fechaCierre              DATE,
    rifIVerifica             VARCHAR2(15),
    idUsuario                NUMBER        NOT NULL,
    idV                      NUMBER,
    nombreH                  VARCHAR2(100),
    nombreP                  VARCHAR2(100),
    nombreMH                 VARCHAR2(100),
    nombreEH                 VARCHAR2(100),
    fechaNuevaProrroga       DATE,
    justificacionProrroga    VARCHAR2(300),
    CONSTRAINT pk_incidencia PRIMARY KEY (numReporte),
    CONSTRAINT fk_inc_usuario FOREIGN KEY (idUsuario) REFERENCES Usuario (id),
    CONSTRAINT fk_inc_via FOREIGN KEY (idV) REFERENCES Via (idV),
    CONSTRAINT fk_inc_hito FOREIGN KEY (nombreH, nombreP, nombreMH, nombreEH)
        REFERENCES Hito (nombreH, nombreP, nombreM, nombreE),
    CONSTRAINT fk_inc_inst_cierra FOREIGN KEY (rifICierra) REFERENCES Institucion (rifI),
    CONSTRAINT fk_inc_inst_verifica FOREIGN KEY (rifIVerifica) REFERENCES Institucion (rifI),
    CONSTRAINT ck_inc_severidad CHECK (nivelSeveridad IN ('bajo', 'medio', 'critico')),
    CONSTRAINT ck_inc_estado CHECK (estadoOperativo IN ('preliminar', 'activo', 'resuelto')),
    CONSTRAINT ck_inc_hora CHECK
        (REGEXP_LIKE(horaDeteccion, '^([01][0-9]|2[0-3]):[0-5][0-9]$')),
    CONSTRAINT ck_inc_fecha_estimada CHECK (fechaEstimadaResolucion >= fechaDeteccion),
    CONSTRAINT ck_inc_fecha_cierre CHECK (fechaCierre IS NULL OR fechaCierre >= fechaDeteccion),
    CONSTRAINT ck_inc_fecha_verif CHECK
        (fechaVerificacion IS NULL OR fechaVerificacion >= fechaDeteccion),
    
    -- fechaCierre no es null <=> rifICierra no es null (igual para verificacion)
    CONSTRAINT ck_inc_cierre_par CHECK
        ((fechaCierre IS NULL AND rifICierra IS NULL)
        OR (fechaCierre IS NOT NULL AND rifICierra IS NOT NULL)),
   
    -- fechaVerificacion no es null <=> rifIVerifica no es null
    CONSTRAINT ck_inc_verif_par CHECK
        ((fechaVerificacion IS NULL AND rifIVerifica IS NULL)
        OR (fechaVerificacion IS NOT NULL AND rifIVerifica IS NOT NULL)),
    
    -- estadoOperativo = 'resuelto' <=> existe cierre
    CONSTRAINT ck_inc_resuelto_cierre CHECK
        ((estadoOperativo = 'resuelto' AND fechaCierre IS NOT NULL)
        OR (estadoOperativo <> 'resuelto' AND fechaCierre IS NULL)),
    
    -- Todos los datos relacionados a Hito van todas null o todas no null
    CONSTRAINT ck_inc_hito_completo CHECK
        ((nombreH IS NULL AND nombreP IS NULL AND nombreMH IS NULL AND nombreEH IS NULL)
        OR (nombreH IS NOT NULL AND nombreP IS NOT NULL AND nombreMH IS NOT NULL AND nombreEH IS NOT NULL)),
    
    -- Afecta un Hito XOR una Via
    CONSTRAINT ck_inc_hito_xor_via CHECK
        ((idV IS NOT NULL AND nombreH IS NULL)
        OR (idV IS NULL AND nombreH IS NOT NULL)),
    
    -- Prorroga
    CONSTRAINT ck_inc_prorroga_par CHECK 
        ((fechaNuevaProrroga IS NULL AND justificacionProrroga IS NULL)
        OR (fechaNuevaProrroga IS NOT NULL AND justificacionProrroga IS NOT NULL)),
    CONSTRAINT ck_inc_prorroga_fecha CHECK
        (fechaNuevaProrroga IS NULL OR fechaNuevaProrroga > fechaEstimadaResolucion)
);


-- ==================== ARCHIVO: 01_tablas_m3.sql ====================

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

-- ==================== ARCHIVO: 02_triggers_m1.sql ====================

-- =====================================================================
-- RutasVenezuela - MODULO 1: Hitos, Territorio y Realidad Aumentada
-- Responsable: Juan Gonzalez
-- Script 2: Triggers de integridad y reglas de negocio (M1)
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

-- ==================== ARCHIVO: 02_triggers_m2.sql ====================

-- =====================================================================
-- RutasVenezuela - MODULO 2: Rutas, Vias, Paradas e Incidencias
-- Responsable: Amelie Moreno
-- Script 2: TRIGGERS
-- =====================================================================

-- INCIDENCIAS

-- 1. Solo Visitante, Guia o Institucion pueden reportar incidencias, no Comercio.
CREATE OR REPLACE TRIGGER trg_inc_reportante
BEFORE INSERT OR UPDATE OF idUsuario ON Incidencia
FOR EACH ROW
DECLARE
    v_vis  NUMBER := 0;
    v_guia NUMBER := 0;
    v_inst NUMBER := 0;
BEGIN
    SELECT COUNT(*) INTO v_vis
    FROM Visitante
    WHERE idUsuario = :NEW.idUsuario;

    SELECT COUNT(*) INTO v_guia
    FROM Guia
    WHERE idUsuario = :NEW.idUsuario;

    SELECT COUNT(*) INTO v_inst
    FROM Institucion
    WHERE idUsuario = :NEW.idUsuario;

    IF (v_vis + v_guia + v_inst) = 0 THEN
        RAISE_APPLICATION_ERROR(-20101,
            'Solo un visitante, un guia o una institucion pueden reportar incidencias.');
    END IF;
END;
/

-- 2. Verificacion de incidencia segun quien reporta:
--    - Visitante/Guia: solo puede estar 'activo' o 'resuelto' si una
--      institucion la verifico; sin verificacion es 'preliminar'.
--    - Institucion: se considera confirmada desde el inicio.
-- ---------------------------------------------------------------------
CREATE OR REPLACE TRIGGER trg_inc_verificacion
BEFORE INSERT OR UPDATE ON Incidencia
FOR EACH ROW
DECLARE
    v_inst NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_inst
    FROM Institucion WHERE idUsuario = :NEW.idUsuario;

    IF v_inst = 0 THEN  -- reporto un visitante o un guia
        IF :NEW.fechaVerificacion IS NULL
            AND :NEW.estadoOperativo <> 'preliminar' THEN
            RAISE_APPLICATION_ERROR(-20102,
                'Una incidencia reportada por un visitante o guia sin verificar debe estar en estado preliminar.');
        END IF;
    END IF;
END;
/

-- 3. Una incidencia 'activo' solo se mantiene si su fecha estimada no ha
--    pasado, o si tiene prorroga justificada cuya fecha nueva no ha vencido.
CREATE OR REPLACE TRIGGER trg_inc_vigencia
BEFORE INSERT OR UPDATE ON Incidencia
FOR EACH ROW
WHEN (NEW.estadoOperativo = 'activo')
BEGIN
    IF :NEW.fechaEstimadaResolucion < TRUNC(SYSDATE)
        AND NOT (:NEW.fechaNuevaProrroga IS NOT NULL
                AND :NEW.justificacionProrroga IS NOT NULL
                AND :NEW.fechaNuevaProrroga >= TRUNC(SYSDATE)) THEN
        RAISE_APPLICATION_ERROR(-20103,
            'Incidencia activa vencida: debe prorrogarse con justificacion o cerrarse.');
    END IF;
END;
/

-- 4. Una ruta no puede ser fija y dinamica a la vez.
CREATE OR REPLACE TRIGGER trg_rutafija_disjunta
BEFORE INSERT OR UPDATE ON RutaFija
FOR EACH ROW
DECLARE
    v_n NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_n FROM RutaDinamica
    WHERE nombreR = :NEW.nombreR AND nombreM = :NEW.nombreM AND nombreE = :NEW.nombreE;
    IF v_n > 0 THEN
        RAISE_APPLICATION_ERROR(-20104, 'La ruta ya es dinamica; no puede ser fija.');
    END IF;
END;
/

CREATE OR REPLACE TRIGGER trg_rutadin_disjunta
BEFORE INSERT OR UPDATE ON RutaDinamica
FOR EACH ROW
DECLARE
    v_n NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_n FROM RutaFija
    WHERE nombreR = :NEW.nombreR AND nombreM = :NEW.nombreM AND nombreE = :NEW.nombreE;
    IF v_n > 0 THEN
        RAISE_APPLICATION_ERROR(-20105, 'La ruta ya es fija; no puede ser dinamica.');
    END IF;
END;
/

-- 5. El orden de los hitos en una ruta no puede tener huecos.
--    Ademas, una ruta con hitos no puede quedar con uno solo tras una baja.
CREATE OR REPLACE TRIGGER trg_scp_integridad
FOR INSERT OR UPDATE OR DELETE ON SeConformaPor
COMPOUND TRIGGER

    TYPE t_ruta  IS RECORD (r VARCHAR2(100), m VARCHAR2(100), e VARCHAR2(100));
    TYPE t_rutas IS TABLE OF t_ruta;
    g_rutas t_rutas := t_rutas();
    g_hubo_baja BOOLEAN := FALSE;

    PROCEDURE agregar(p_r VARCHAR2, p_m VARCHAR2, p_e VARCHAR2) IS
    BEGIN
        g_rutas.EXTEND;
        g_rutas(g_rutas.LAST).r := p_r;
        g_rutas(g_rutas.LAST).m := p_m;
        g_rutas(g_rutas.LAST).e := p_e;
    END;

    AFTER EACH ROW IS
    BEGIN
        IF DELETING OR UPDATING THEN
            agregar(:OLD.nombreR, :OLD.nombreM, :OLD.nombreE);
            g_hubo_baja := TRUE;
        END IF;
        IF INSERTING OR UPDATING THEN
            agregar(:NEW.nombreR, :NEW.nombreM, :NEW.nombreE);
        END IF;
    END AFTER EACH ROW;

    AFTER STATEMENT IS
        v_n   NUMBER;
        v_max NUMBER;
    BEGIN
        FOR i IN 1 .. g_rutas.COUNT LOOP
            SELECT COUNT(*), NVL(MAX(orden), 0) INTO v_n, v_max
            FROM SeConformaPor
            WHERE nombreR = g_rutas(i).r
              AND nombreM = g_rutas(i).m
              AND nombreE = g_rutas(i).e;

            IF v_n > 0 AND v_max <> v_n THEN
                RAISE_APPLICATION_ERROR(-20106,
                    'El orden de los hitos de la ruta ' || g_rutas(i).r ||
                    ' tiene huecos: debe ir de 1 a n sin saltos.');
            END IF;
            IF g_hubo_baja AND v_n = 1 THEN
                RAISE_APPLICATION_ERROR(-20107,
                    'Una ruta debe tener al menos dos hitos (ruta ' || g_rutas(i).r || ').');
            END IF;
        END LOOP;
    END AFTER STATEMENT;

END trg_scp_integridad;
/

-- 6. Una parada solo puede ser punto de transbordo si esta 'activa' y
--    ninguna de sus vias tiene cierre total por mantenimiento.

-- 6a. Al registrar la parada como transbordo
CREATE OR REPLACE TRIGGER trg_transbordo_valido
BEFORE INSERT OR UPDATE ON EsTransbordoDe
FOR EACH ROW
DECLARE
    v_estado ParadaTransporte.estadoOperativo%TYPE;
    v_cierre NUMBER;
BEGIN
    SELECT estadoOperativo INTO v_estado
    FROM ParadaTransporte WHERE codPT = :NEW.codPT;

    IF v_estado <> 'activa' THEN
        RAISE_APPLICATION_ERROR(-20108,
            'La parada ' || :NEW.codPT || ' no esta activa; no puede ser punto de transbordo.');
    END IF;

    SELECT COUNT(*) INTO v_cierre
    FROM LocalizadaEn l JOIN Via v ON v.idV = l.idV
    WHERE l.codPT = :NEW.codPT
      AND v.estadoOperativo = 'cierre total por mantenimiento';

    IF v_cierre > 0 THEN
        RAISE_APPLICATION_ERROR(-20109,
            'La parada ' || :NEW.codPT || ' tiene una via con cierre total; no puede ser transbordo.');
    END IF;
EXCEPTION
    WHEN NO_DATA_FOUND THEN NULL;  -- para que la FK reporte la parada inexistente
END;
/

-- 6b. Al cambiar el estado de una parada que ya es transbordo
CREATE OR REPLACE TRIGGER trg_parada_estado_transbordo
BEFORE UPDATE OF estadoOperativo ON ParadaTransporte
FOR EACH ROW
WHEN (NEW.estadoOperativo <> 'activa')
DECLARE
    v_n NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_n FROM EsTransbordoDe WHERE codPT = :NEW.codPT;
    IF v_n > 0 THEN
        RAISE_APPLICATION_ERROR(-20110,
            'La parada ' || :NEW.codPT || ' es punto de transbordo de alguna ruta; debe seguir activa. Quitala primero de esas rutas.');
    END IF;
END;
/

-- 6c. Al poner una via en cierre total
CREATE OR REPLACE TRIGGER trg_via_cierre_transbordo
BEFORE UPDATE OF estadoOperativo ON Via
FOR EACH ROW
WHEN (NEW.estadoOperativo = 'cierre total por mantenimiento')
DECLARE
    v_n NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_n
    FROM LocalizadaEn l JOIN EsTransbordoDe t ON t.codPT = l.codPT
    WHERE l.idV = :NEW.idV;
    IF v_n > 0 THEN
        RAISE_APPLICATION_ERROR(-20111,
            'La via tiene paradas que son puntos de transbordo; no puede tener cierre total.');
    END IF;
END;
/

-- 6d. Al asociar una parada (transbordo) a una via en cierre total
CREATE OR REPLACE TRIGGER trg_loc_transbordo
BEFORE INSERT OR UPDATE ON LocalizadaEn
FOR EACH ROW
DECLARE
    v_estado Via.estadoOperativo%TYPE;
    v_n      NUMBER;
BEGIN
    SELECT estadoOperativo INTO v_estado FROM Via WHERE idV = :NEW.idV;
    IF v_estado = 'cierre total por mantenimiento' THEN
        SELECT COUNT(*) INTO v_n FROM EsTransbordoDe WHERE codPT = :NEW.codPT;
        IF v_n > 0 THEN
            RAISE_APPLICATION_ERROR(-20112,
                'La parada es punto de transbordo; no puede ubicarse en una via con cierre total.');
        END IF;
    END IF;
EXCEPTION
    WHEN NO_DATA_FOUND THEN NULL;  -- para que la FK reporte la via inexistente
END;
/

-- ==================== ARCHIVO: 02_triggers_m3.sql ====================

-- =====================================================================
-- RutasVenezuela - MODULO 3: actores, experiencias, credenciales y evaluaciones
-- Responsable: Marcello Fasano
-- Script 3: TRIGGERS
-- =====================================================================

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
         WHERE docIdentidad = :NEW.docIdentidad
           AND nombreR = :NEW.nombreR AND nombreM = :NEW.nombreM AND nombreE = :NEW.nombreE
           AND completado = 1;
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

        IF v_libre = 0 THEN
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

-- ==================== ARCHIVO: 03_procedimientos_m1.sql ====================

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

-- ==================== ARCHIVO: 03_procedimientos_m2.sql ====================

-- =====================================================================
-- RutasVenezuela - MODULO 2: Rutas, Vias, Paradas e Incidencias
-- Responsable: Amelie Moreno
-- Script 3: PROCEDIMIENTOS
-- =====================================================================

-- 3.1. RF-11: Crear Ruta Fija con 2 hitos iniciales y 1 via
CREATE OR REPLACE PROCEDURE sp_crear_ruta_fija (
    p_nombreR         IN VARCHAR2,
    p_nombreM         IN VARCHAR2,
    p_nombreE         IN VARCHAR2,
    p_duracion        IN NUMBER,
    p_mejorHoraInicio IN VARCHAR2,
    p_nivelDificultad IN VARCHAR2,
    p_idV             IN NUMBER,
    p_hito1           IN VARCHAR2,
    p_parroquia1      IN VARCHAR2,
    p_hito2           IN VARCHAR2,
    p_parroquia2      IN VARCHAR2
)
IS
BEGIN
    INSERT INTO Ruta (nombreR, nombreM, nombreE, duracion, mejorHoraInicio, nivelDificultad)
    VALUES (p_nombreR, p_nombreM, p_nombreE, p_duracion, p_mejorHoraInicio, p_nivelDificultad);

    INSERT INTO RutaFija (nombreR, nombreM, nombreE)
    VALUES (p_nombreR, p_nombreM, p_nombreE);

    INSERT INTO SeDesplegaEn (nombreR, nombreM, nombreE, idV)
    VALUES (p_nombreR, p_nombreM, p_nombreE, p_idV);

    INSERT INTO SeConformaPor (nombreR, nombreM, nombreE, nombreH, nombreP, nombreMH, nombreEH, orden)
    VALUES (p_nombreR, p_nombreM, p_nombreE, p_hito1, p_parroquia1, p_nombreM, p_nombreE, 1);

    INSERT INTO SeConformaPor (nombreR, nombreM, nombreE, nombreH, nombreP, nombreMH, nombreEH, orden)
    VALUES (p_nombreR, p_nombreM, p_nombreE, p_hito2, p_parroquia2, p_nombreM, p_nombreE, 2);
END;
/

-- 3.2. RF-12: Crear Ruta Dinamica personalizada con preferencias de transporte
CREATE OR REPLACE PROCEDURE sp_crear_ruta_dinamica (
    p_nombreR         IN VARCHAR2,
    p_nombreM         IN VARCHAR2,
    p_nombreE         IN VARCHAR2,
    p_docIdentidadVis IN VARCHAR2,
    p_duracion        IN NUMBER,
    p_mejorHoraInicio IN VARCHAR2,
    p_nivelDificultad IN VARCHAR2,
    p_prefTransporte  IN VARCHAR2,
    p_idV             IN NUMBER,
    p_hito1           IN VARCHAR2,
    p_parroquia1      IN VARCHAR2,
    p_hito2           IN VARCHAR2,
    p_parroquia2      IN VARCHAR2
)
IS
BEGIN
    INSERT INTO Ruta (nombreR, nombreM, nombreE, duracion, mejorHoraInicio, nivelDificultad)
    VALUES (p_nombreR, p_nombreM, p_nombreE, p_duracion, p_mejorHoraInicio, p_nivelDificultad);

    INSERT INTO RutaDinamica (nombreR, nombreM, nombreE, docIdentidadVis)
    VALUES (p_nombreR, p_nombreM, p_nombreE, p_docIdentidadVis);

    IF p_prefTransporte IS NOT NULL THEN
        INSERT INTO PrefTransporte (nombreR, nombreM, nombreE, valor)
        VALUES (p_nombreR, p_nombreM, p_nombreE, p_prefTransporte);
    END IF;

    INSERT INTO SeDesplegaEn (nombreR, nombreM, nombreE, idV)
    VALUES (p_nombreR, p_nombreM, p_nombreE, p_idV);

    INSERT INTO SeConformaPor (nombreR, nombreM, nombreE, nombreH, nombreP, nombreMH, nombreEH, orden)
    VALUES (p_nombreR, p_nombreM, p_nombreE, p_hito1, p_parroquia1, p_nombreM, p_nombreE, 1);

    INSERT INTO SeConformaPor (nombreR, nombreM, nombreE, nombreH, nombreP, nombreMH, nombreEH, orden)
    VALUES (p_nombreR, p_nombreM, p_nombreE, p_hito2, p_parroquia2, p_nombreM, p_nombreE, 2);
END;
/

-- 3.3. RF-21: Actualizar metadatos de una ruta
CREATE OR REPLACE PROCEDURE sp_actualizar_ruta (
    p_nombreR         IN VARCHAR2,
    p_nombreM         IN VARCHAR2,
    p_nombreE         IN VARCHAR2,
    p_duracion        IN NUMBER,
    p_mejorHoraInicio IN VARCHAR2,
    p_nivelDificultad IN VARCHAR2
)
IS
BEGIN
    UPDATE Ruta
    SET duracion        = p_duracion,
        mejorHoraInicio = p_mejorHoraInicio,
        nivelDificultad = p_nivelDificultad
    WHERE nombreR = p_nombreR
      AND nombreM = p_nombreM
      AND nombreE = p_nombreE;

    IF SQL%ROWCOUNT = 0 THEN
        RAISE_APPLICATION_ERROR(-20120, 'Ruta no encontrada para actualizar.');
    END IF;
END;
/

-- 3.4. RF-21: Agregar un hito al final de una ruta
CREATE OR REPLACE PROCEDURE sp_agregar_hito_ruta (
    p_nombreR IN VARCHAR2,
    p_nombreM IN VARCHAR2,
    p_nombreE IN VARCHAR2,
    p_nombreH IN VARCHAR2,
    p_nombreP IN VARCHAR2,
    p_nombreMH IN VARCHAR2,
    p_nombreEH IN VARCHAR2
)
IS
    v_next_orden NUMBER;
BEGIN
    SELECT NVL(MAX(orden), 0) + 1 INTO v_next_orden
    FROM SeConformaPor
    WHERE nombreR = p_nombreR AND nombreM = p_nombreM AND nombreE = p_nombreE;

    INSERT INTO SeConformaPor (nombreR, nombreM, nombreE, nombreH, nombreP, nombreMH, nombreEH, orden)
    VALUES (p_nombreR, p_nombreM, p_nombreE, p_nombreH, p_nombreP, p_nombreMH, p_nombreEH, v_next_orden);
END;
/

-- 3.5. RF-21: Quitar un hito de una ruta manteniendo minimo 2 hitos y sin huecos en sus ordenes
CREATE OR REPLACE PROCEDURE sp_quitar_hito_ruta (
    p_nombreR IN VARCHAR2,
    p_nombreM IN VARCHAR2,
    p_nombreE IN VARCHAR2,
    p_orden   IN NUMBER
)
IS
    v_total NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_total
    FROM SeConformaPor
    WHERE nombreR = p_nombreR AND nombreM = p_nombreM AND nombreE = p_nombreE;

    IF v_total <= 2 THEN
        RAISE_APPLICATION_ERROR(-20121, 'No se puede quitar: toda ruta debe conservar minimo 2 hitos.');
    END IF;

    IF p_orden < 1 OR p_orden > v_total THEN
        RAISE_APPLICATION_ERROR(-20122, 'Posicion de hito invalida.');
    END IF;

    IF p_orden = v_total THEN
        DELETE FROM SeConformaPor
        WHERE nombreR = p_nombreR AND nombreM = p_nombreM AND nombreE = p_nombreE AND orden = p_orden;
    ELSE
        -- Mover el elemento q quiero borrar a la ultima posicion y correr los demas hacia arriba
        UPDATE SeConformaPor
        SET orden = CASE WHEN orden = p_orden THEN v_total ELSE orden - 1 END
        WHERE nombreR = p_nombreR AND nombreM = p_nombreM AND nombreE = p_nombreE AND orden >= p_orden;

        DELETE FROM SeConformaPor
        WHERE nombreR = p_nombreR AND nombreM = p_nombreM AND nombreE = p_nombreE AND orden = v_total;
    END IF;
END;
/

-- 3.6. RF-21: Reordenar dos hitos dentro de una ruta
CREATE OR REPLACE PROCEDURE sp_reordenar_hito_ruta (
    p_nombreR IN VARCHAR2,
    p_nombreM IN VARCHAR2,
    p_nombreE IN VARCHAR2,
    p_orden_a IN NUMBER,
    p_orden_b IN NUMBER
)
IS
BEGIN
    IF p_orden_a = p_orden_b THEN
        RETURN;
    END IF;

    UPDATE SeConformaPor
    SET orden = CASE
        WHEN orden = p_orden_a THEN p_orden_b
        WHEN orden = p_orden_b THEN p_orden_a
        ELSE orden
    END
    WHERE nombreR = p_nombreR
      AND nombreM = p_nombreM
      AND nombreE = p_nombreE
      AND orden IN (p_orden_a, p_orden_b);
END;
/

-- 3.7. RF-21: Adscribir guia a una ruta
CREATE OR REPLACE PROCEDURE sp_asignar_guia_ruta (
    p_codLicencia IN VARCHAR2,
    p_nroRegistro IN VARCHAR2,
    p_nombreR     IN VARCHAR2,
    p_nombreM     IN VARCHAR2,
    p_nombreE     IN VARCHAR2
)
IS
BEGIN
    INSERT INTO Adscribe (codLicencia, nroRegistro, nombreR, nombreM, nombreE)
    VALUES (p_codLicencia, p_nroRegistro, p_nombreR, p_nombreM, p_nombreE);
END;
/

-- 3.8. RF-24: Eliminar ruta dinamica respetando dependencias (recorridos)
CREATE OR REPLACE PROCEDURE sp_eliminar_ruta_dinamica (
    p_nombreR IN VARCHAR2,
    p_nombreM IN VARCHAR2,
    p_nombreE IN VARCHAR2
)
IS
    v_es_dinamica NUMBER := 0;
    v_recorridos  NUMBER := 0;
BEGIN
    SELECT COUNT(*) INTO v_es_dinamica
    FROM RutaDinamica
    WHERE nombreR = p_nombreR AND nombreM = p_nombreM AND nombreE = p_nombreE;

    IF v_es_dinamica = 0 THEN
        RAISE_APPLICATION_ERROR(-20123, 'Solo se permite eliminar rutas dinamicas mediante esta operacion.');
    END IF;

    SELECT COUNT(*) INTO v_recorridos
    FROM Recorrido
    WHERE nombreR = p_nombreR AND nombreM = p_nombreM AND nombreE = p_nombreE;

    IF v_recorridos > 0 THEN
        RAISE_APPLICATION_ERROR(-20124, 'La ruta dinamica posee historial de recorridos y no puede eliminarse.');
    END IF;

    DELETE FROM Ruta
    WHERE nombreR = p_nombreR AND nombreM = p_nombreM AND nombreE = p_nombreE;
END;
/

-- 3.9. RF-13 / RF-22 / RF-24: CRUD de Vias
CREATE OR REPLACE PROCEDURE sp_registrar_via (
    p_nombre           IN  VARCHAR2,
    p_tipo             IN  VARCHAR2,
    p_condicionTerreno IN  VARCHAR2,
    p_longitud         IN  NUMBER,
    p_latitud          IN  NUMBER,
    p_elevacion        IN  NUMBER,
    p_modo_inicial     IN  VARCHAR2,
    p_idV_out          OUT NUMBER
)
IS
BEGIN
    INSERT INTO Via (nombre, tipo, estadoOperativo, condicionTerreno, longitud, latitud, elevacion)
    VALUES (p_nombre, p_tipo, 'operativa', p_condicionTerreno, p_longitud, p_latitud, p_elevacion)
    RETURNING idV INTO p_idV_out;

    IF p_modo_inicial IS NOT NULL THEN
        INSERT INTO Modos (idV, valor) VALUES (p_idV_out, p_modo_inicial);
    END IF;
END;
/

CREATE OR REPLACE PROCEDURE sp_actualizar_via (
    p_idV              IN NUMBER,
    p_estadoOperativo  IN VARCHAR2,
    p_condicionTerreno IN VARCHAR2
)
IS
BEGIN
    UPDATE Via
    SET estadoOperativo  = p_estadoOperativo,
        condicionTerreno = p_condicionTerreno
    WHERE idV = p_idV;

    IF SQL%ROWCOUNT = 0 THEN
        RAISE_APPLICATION_ERROR(-20125, 'Via no encontrada.');
    END IF;
END;
/

CREATE OR REPLACE PROCEDURE sp_eliminar_via (
    p_idV IN NUMBER
)
IS
    v_rutas NUMBER := 0;
BEGIN
    SELECT COUNT(*) INTO v_rutas FROM SeDesplegaEn WHERE idV = p_idV;
    IF v_rutas > 0 THEN
        RAISE_APPLICATION_ERROR(-20126, 'No se puede eliminar la via porque esta asociada a rutas.');
    END IF;

    DELETE FROM Via WHERE idV = p_idV;
END;
/

-- 3.10. RF-14 / RF-22 / RF-24: CRUD de Paradas de Transporte
CREATE OR REPLACE PROCEDURE sp_registrar_parada (
    p_codPT             IN VARCHAR2,
    p_nombrePT          IN VARCHAR2,
    p_modalidad         IN VARCHAR2,
    p_tarifaBasica      IN NUMBER,
    p_nivelDiscapacidad IN VARCHAR2,
    p_longitud          IN NUMBER,
    p_latitud           IN NUMBER,
    p_elevacion         IN NUMBER,
    p_frecuencia        IN NUMBER,
    p_capacidadAforo    IN NUMBER,
    p_apertura          IN VARCHAR2,
    p_cierre            IN VARCHAR2,
    p_idV               IN NUMBER,
    p_equipamiento      IN VARCHAR2 DEFAULT NULL
)
IS
BEGIN
    INSERT INTO ParadaTransporte (
        codPT, nombrePT, modalidad, tarifaBasica, nivelDiscapacidad,
        longitud, latitud, elevacion, estadoOperativo, frecuencia,
        capacidadAforo, apertura, cierre
    ) VALUES (
        p_codPT, p_nombrePT, p_modalidad, p_tarifaBasica, p_nivelDiscapacidad,
        p_longitud, p_latitud, p_elevacion, 'activa', p_frecuencia,
        p_capacidadAforo, p_apertura, p_cierre
    );

    INSERT INTO LocalizadaEn (codPT, idV) VALUES (p_codPT, p_idV);

    IF p_equipamiento IS NOT NULL THEN
        INSERT INTO Equipamiento (codPT, valor) VALUES (p_codPT, p_equipamiento);
    END IF;
END;
/

CREATE OR REPLACE PROCEDURE sp_actualizar_parada (
    p_codPT           IN VARCHAR2,
    p_estadoOperativo IN VARCHAR2,
    p_tarifaBasica    IN NUMBER,
    p_frecuencia      IN NUMBER,
    p_apertura        IN VARCHAR2,
    p_cierre          IN VARCHAR2
)
IS
BEGIN
    UPDATE ParadaTransporte
    SET estadoOperativo = p_estadoOperativo,
        tarifaBasica    = p_tarifaBasica,
        frecuencia      = p_frecuencia,
        apertura        = p_apertura,
        cierre          = p_cierre
    WHERE codPT = p_codPT;

    IF SQL%ROWCOUNT = 0 THEN
        RAISE_APPLICATION_ERROR(-20127, 'Parada no encontrada.');
    END IF;
END;
/

CREATE OR REPLACE PROCEDURE sp_eliminar_parada (
    p_codPT IN VARCHAR2
)
IS
    v_transbordo NUMBER := 0;
BEGIN
    SELECT COUNT(*) INTO v_transbordo FROM EsTransbordoDe WHERE codPT = p_codPT;
    IF v_transbordo > 0 THEN
        RAISE_APPLICATION_ERROR(-20128, 'No se puede eliminar la parada porque es punto de transbordo en una ruta.');
    END IF;

    DELETE FROM AllegadaA WHERE codPT = p_codPT;
    DELETE FROM ParadaTransporte WHERE codPT = p_codPT;
END;
/

-- 3.11. RF-15 / RF-23: Gestion de Incidencias
CREATE OR REPLACE PROCEDURE sp_reportar_incidencia (
    p_descripcion             IN  VARCHAR2,
    p_fechaEstimadaResolucion IN  DATE,
    p_nivelSeveridad          IN  VARCHAR2,
    p_idUsuario               IN  NUMBER,
    p_idV                     IN  NUMBER   DEFAULT NULL,
    p_nombreH                 IN  VARCHAR2 DEFAULT NULL,
    p_nombreP                 IN  VARCHAR2 DEFAULT NULL,
    p_nombreMH                IN  VARCHAR2 DEFAULT NULL,
    p_nombreEH                IN  VARCHAR2 DEFAULT NULL,
    p_numReporte_out          OUT NUMBER
)
IS
    v_rifI Institucion.rifI%TYPE := NULL;
    v_estado VARCHAR2(15) := 'preliminar';
    v_fechaVerif DATE := NULL;
BEGIN
    BEGIN
        SELECT rifI INTO v_rifI FROM Institucion WHERE idUsuario = p_idUsuario;
        v_estado := 'activo';
        v_fechaVerif := TRUNC(SYSDATE);
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            v_rifI := NULL;
            v_estado := 'preliminar';
            v_fechaVerif := NULL;
    END;

    INSERT INTO Incidencia (
        descripcion, fechaDeteccion, horaDeteccion, fechaEstimadaResolucion,
        nivelSeveridad, estadoOperativo, fechaVerificacion, rifIVerifica,
        idUsuario, idV, nombreH, nombreP, nombreMH, nombreEH
    ) VALUES (
        p_descripcion,
        TRUNC(SYSDATE),
        TO_CHAR(SYSDATE, 'HH24:MI'),
        TRUNC(p_fechaEstimadaResolucion),
        p_nivelSeveridad,
        v_estado,
        v_fechaVerif,
        v_rifI,
        p_idUsuario,
        p_idV,
        p_nombreH,
        p_nombreP,
        p_nombreMH,
        p_nombreEH
    )
    RETURNING numReporte INTO p_numReporte_out;
END;
/

CREATE OR REPLACE PROCEDURE sp_verificar_incidencia (
    p_numReporte     IN NUMBER,
    p_rifIVerifica   IN VARCHAR2,
    p_nivelSeveridad IN VARCHAR2
)
IS
BEGIN
    UPDATE Incidencia
    SET estadoOperativo   = 'activo',
        fechaVerificacion = TRUNC(SYSDATE),
        rifIVerifica      = p_rifIVerifica,
        nivelSeveridad    = p_nivelSeveridad
    WHERE numReporte = p_numReporte
      AND estadoOperativo = 'preliminar';

    IF SQL%ROWCOUNT = 0 THEN
        RAISE_APPLICATION_ERROR(-20129, 'La incidencia no existe o no esta en estado preliminar.');
    END IF;
END;
/

CREATE OR REPLACE PROCEDURE sp_prorrogar_incidencia (
    p_numReporte            IN NUMBER,
    p_fechaNuevaProrroga    IN DATE,
    p_justificacionProrroga IN VARCHAR2
)
IS
BEGIN
    UPDATE Incidencia
    SET fechaNuevaProrroga    = TRUNC(p_fechaNuevaProrroga),
        justificacionProrroga = p_justificacionProrroga
    WHERE numReporte = p_numReporte
      AND estadoOperativo IN ('preliminar', 'activo');

    IF SQL%ROWCOUNT = 0 THEN
        RAISE_APPLICATION_ERROR(-20130, 'No se pudo prorrogar la incidencia.');
    END IF;
END;
/

CREATE OR REPLACE PROCEDURE sp_cerrar_incidencia (
    p_numReporte IN NUMBER,
    p_rifICierra IN VARCHAR2
)
IS
BEGIN
    UPDATE Incidencia
    SET estadoOperativo = 'resuelto',
        fechaCierre     = TRUNC(SYSDATE),
        rifICierra      = p_rifICierra
    WHERE numReporte = p_numReporte
      AND estadoOperativo <> 'resuelto';

    IF SQL%ROWCOUNT = 0 THEN
        RAISE_APPLICATION_ERROR(-20131, 'La incidencia no existe o ya esta resuelta.');
    END IF;
END;
/

-- 3.12. RF-16: Historial de Recorridos
CREATE OR REPLACE PROCEDURE sp_iniciar_recorrido (
    p_nombreR         IN  VARCHAR2,
    p_nombreM         IN  VARCHAR2,
    p_nombreE         IN  VARCHAR2,
    p_docIdentidadVis IN  VARCHAR2,
    p_idR_out         OUT NUMBER
)
IS
BEGIN
    INSERT INTO Recorrido (fechaInicio, completado, nombreR, nombreM, nombreE, docIdentidadVis)
    VALUES (TRUNC(SYSDATE), 'N', p_nombreR, p_nombreM, p_nombreE, p_docIdentidadVis)
    RETURNING idR INTO p_idR_out;
END;
/

CREATE OR REPLACE PROCEDURE sp_completar_recorrido (
    p_idR IN NUMBER
)
IS
BEGIN
    UPDATE Recorrido
    SET completado = 'S',
        fechaFin   = GREATEST(TRUNC(SYSDATE), fechaInicio)
    WHERE idR = p_idR
      AND completado = 'N';

    IF SQL%ROWCOUNT = 0 THEN
        RAISE_APPLICATION_ERROR(-20132, 'Recorrido no encontrado o ya completado.');
    END IF;
END;
/

-- ==================== ARCHIVO: 03_procedimientos_m3.sql ====================

-- =====================================================================
-- RutasVenezuela - MODULO 3: actores, experiencias, credenciales y evaluaciones
-- Responsable: Marcello Fasano
-- Script 3: PROCEDIMIENTOS
-- =====================================================================

-- 3.1 RF-29: Crear la cuenta de acceso y devolver el id generado
CREATE OR REPLACE PROCEDURE crear_usuario (
    p_contrasena IN  VARCHAR2,
    p_idUsuario  OUT NUMBER
)
IS
BEGIN
    INSERT INTO Usuario (contrasena)
    VALUES (p_contrasena)
    RETURNING id INTO p_idUsuario;
END crear_usuario;
/

-- 3.2 RF-25: Registrar visitante (crea primero su Usuario y luego el Visitante)
CREATE OR REPLACE PROCEDURE registrar_visitante (
    p_docIdentidad  IN VARCHAR2,
    p_nombres       IN VARCHAR2,
    p_apellidos     IN VARCHAR2,
    p_tlfEmergencia IN VARCHAR2,
    p_gSanguineo    IN VARCHAR2,
    p_paisOrigen    IN VARCHAR2,
    p_idiomaNativo  IN VARCHAR2,
    p_contrasena    IN VARCHAR2
)
IS
    v_idUsuario Usuario.id%TYPE;
BEGIN
    -- Primero creo el Usuario, porque Visitante.idUsuario es una FK obligatoria
    crear_usuario(p_contrasena, v_idUsuario);

    INSERT INTO Visitante (docIdentidad, nombres, apellidos, tlfEmergencia,
                           gSanguineo, paisOrigen, idiomaNativo, idUsuario)
    VALUES (p_docIdentidad, p_nombres, p_apellidos, p_tlfEmergencia,
            p_gSanguineo, p_paisOrigen, p_idiomaNativo, v_idUsuario);
END registrar_visitante;
/


-- Agregar el att multival accesibilidad (se llama una vez por valor)
CREATE OR REPLACE PROCEDURE agregar_accesibilidad (
    p_docIdentidad IN VARCHAR2,
    p_valor        IN VARCHAR2
)
IS
BEGIN
    INSERT INTO eAccesibilidad (docIdentidad, valor)
    VALUES (p_docIdentidad, p_valor);
END agregar_accesibilidad;
/

-- 3.3 RF-26: Registrar guía (crea primero su Usuario y luego el Guia)
CREATE OR REPLACE PROCEDURE registrar_guia (
    p_codLicencia  IN VARCHAR2,
    p_nroRegistro  IN VARCHAR2,
    p_acreditacion IN VARCHAR2,
    p_anosTrayectoria IN NUMBER,
    p_tarifa       IN NUMBER,
    p_zona         IN VARCHAR2,
    p_contrasena   IN VARCHAR2
)
IS
    v_idUsuario Usuario.id%TYPE;
BEGIN
    -- Primero creo el Usuario, porque Guia.idUsuario es una FK obligatoria
    crear_usuario(p_contrasena, v_idUsuario);
    
    INSERT INTO Guia (codLicencia, nroRegistro, acreditacion, anosTrayectoria,
                      tarifa, zona, idUsuario)
    VALUES (p_codLicencia, p_nroRegistro, p_acreditacion, p_anosTrayectoria,
            p_tarifa, p_zona, v_idUsuario);
END registrar_guia;
/

CREATE OR REPLACE PROCEDURE agregar_especialidad (
    p_codLicencia IN VARCHAR2,
    p_nroRegistro IN VARCHAR2,
    p_valor       IN VARCHAR2
)
IS
BEGIN
    INSERT INTO especialidades (codLicencia, nroRegistro, valor)
    VALUES (p_codLicencia, p_nroRegistro, p_valor);
END agregar_especialidad;
/

CREATE OR REPLACE PROCEDURE agregar_idioma (
    p_codLicencia IN VARCHAR2,
    p_nroRegistro IN VARCHAR2,
    p_valor       IN VARCHAR2
)
IS
BEGIN
    INSERT INTO idiomas (codLicencia, nroRegistro, valor)
    VALUES (p_codLicencia, p_nroRegistro, p_valor);
END agregar_idioma;
/

-- 3.4 RF-27: Registrar comercio (crea primero su Usuario y luego el Comercio)
CREATE OR REPLACE PROCEDURE registrar_comercio (
    p_rifJ            IN VARCHAR2,
    p_razonSocial     IN VARCHAR2,
    p_categoria       IN VARCHAR2,
    p_horario         IN VARCHAR2,
    p_aforo           IN NUMBER,
    p_nroPSanitario   IN VARCHAR2,
    p_cuentaBancaria IN VARCHAR2,
    p_contrasena      IN VARCHAR2
)
IS
BEGIN
    -- Primero creo el Usuario, porque Comercio.idUsuario es una FK obligatoria
    crear_usuario(p_contrasena, v_idUsuario);
    
    INSERT INTO Comercio (rifJ, razonSocial, categoria, horario, aforo,
                          nroPSanitario, cuentaBancaria, idUsuario)
    VALUES (p_rifJ, p_razonSocial, p_categoria, p_horario, p_aforo,
            p_nroPSanitario, p_cuentaBancaria, v_idUsuario);
END registrar_comercio;
/

-- 3.5 RF-28: Registrar instituciones 
CREATE OR REPLACE PROCEDURE registrar_institucion (
    p_rifI          IN VARCHAR2,
    p_denomOf       IN VARCHAR2,
    p_nivelTerritorial IN VARCHAR2,
    p_decretoAP     IN VARCHAR2,
    p_contrasena    IN VARCHAR2
)
IS 
BEGIN
    -- Primero creo el Usuario, porque Institucion.idUsuario es una FK obligatoria
    crear_usuario(p_contrasena, v_idUsuario);
    
    INSERT INTO Institucion (rifI, denomOf, nivelTerritorial, decretoAP, idUsuario)
    VALUES (p_rifI, p_denomOf, p_nivelTerritorial, p_decretoAP, v_idUsuario);
END registrar_institucion;

-- 3.6 RF-30: Crear una experiencia promocional 
CREATE OR REPLACE PROCEDURE crear_experiencia (
    p_titulo               IN VARCHAR2,
    p_fechaActivacion      IN DATE,
    p_descripcion          IN VARCHAR2,
    p_fechaVencimiento     IN DATE,
    p_precioTotal          IN NUMBER,
    p_descuento            IN NUMBER,
    p_cupoMaxParticipantes IN NUMBER,
    p_codPromocional       IN VARCHAR2,
    p_codLicencia          IN VARCHAR2,
    p_nroRegistro          IN VARCHAR2,
    p_rifJ                 IN VARCHAR2,
    p_nombreR              IN VARCHAR2,
    p_nombreM              IN VARCHAR2,
    p_nombreE              IN VARCHAR2
)
IS
BEGIN
    INSERT INTO Experiencia (titulo, fechaActivacion, descripcion, fechaVencimiento,
                             precioTotal, descuento, cupoMaxParticipantes, codPromocional,
                             codLicencia, nroRegistro, rifJ, nombreR, nombreM, nombreE)
    VALUES (p_titulo, p_fechaActivacion, p_descripcion, p_fechaVencimiento,
            p_precioTotal, p_descuento, p_cupoMaxParticipantes, p_codPromocional,
            p_codLicencia, p_nroRegistro, p_rifJ, p_nombreR, p_nombreM, p_nombreE);
END crear_experiencia;
/

-- 3.7 RF-31: Emitir credencial
CREATE OR REPLACE PROCEDURE emitir_credencial (
    p_codCredencial     IN VARCHAR2,
    p_fecha             IN DATE,
    p_hora              IN VARCHAR2,
    p_monto             IN NUMBER,
    p_cantBeneficiarios IN NUMBER,
    p_docIdentidad      IN VARCHAR2,
    p_codLicencia       IN VARCHAR2 DEFAULT NULL,
    p_nroRegistro       IN VARCHAR2 DEFAULT NULL,
    p_rifJ              IN VARCHAR2 DEFAULT NULL,
    p_nombreH           IN VARCHAR2 DEFAULT NULL,
    p_nombreP           IN VARCHAR2 DEFAULT NULL,
    p_nombreMH          IN VARCHAR2 DEFAULT NULL,
    p_nombreEH          IN VARCHAR2 DEFAULT NULL
)
IS
BEGIN
    -- El RF-31 pide un validador: un guía o un comercio aliado
    IF p_codLicencia IS NULL AND p_rifJ IS NULL THEN
        RAISE_APPLICATION_ERROR(-20001,
            'La credencial necesita un guía o un comercio validador');
    END IF;

    INSERT INTO CredencialAcceso (codCredencial, fecha, hora, monto, estado,
                                  cantBeneficiarios, docIdentidad,
                                  codLicencia, nroRegistro, rifJ,
                                  nombreH, nombreP, nombreMH, nombreEH)
    VALUES (p_codCredencial, p_fecha, p_hora, p_monto, 'Emitida',
            p_cantBeneficiarios, p_docIdentidad,
            p_codLicencia, p_nroRegistro, p_rifJ,
            p_nombreH, p_nombreP, p_nombreMH, p_nombreEH);
END emitir_credencial;
/

-- 3.8 RF-32: Registrar evaluación
CREATE OR REPLACE PROCEDURE registrar_evaluacion (
    p_calificacion    IN  NUMBER,
    p_indiceSeguridad IN  NUMBER,
    p_comentario      IN  VARCHAR2,
    p_docIdentidad    IN  VARCHAR2,
    p_codResena       OUT NUMBER,
    p_nombreR         IN  VARCHAR2 DEFAULT NULL,
    p_nombreM         IN  VARCHAR2 DEFAULT NULL,
    p_nombreE         IN  VARCHAR2 DEFAULT NULL,
    p_nombreH         IN  VARCHAR2 DEFAULT NULL,
    p_nombreP         IN  VARCHAR2 DEFAULT NULL,
    p_nombreMH        IN  VARCHAR2 DEFAULT NULL,
    p_nombreEH        IN  VARCHAR2 DEFAULT NULL
)
IS
    v_cuenta NUMBER;
BEGIN
    -- Debe evaluarse una ruta, un hito, o ambos
    IF p_nombreR IS NULL AND p_nombreH IS NULL THEN
        RAISE_APPLICATION_ERROR(-20002,
            'Debe indicar la ruta o el hito que se evalúa');
    END IF;

    -- Si evalúa una ruta: el visitante debe haber completado el recorrido
    IF p_nombreR IS NOT NULL THEN
        SELECT COUNT(*) INTO v_cuenta
        FROM Recorrido
        WHERE docIdentidad = p_docIdentidad
          AND nombreR = p_nombreR
          AND nombreM = p_nombreM
          AND nombreE = p_nombreE
          AND completado = 1;

        IF v_cuenta = 0 THEN
            RAISE_APPLICATION_ERROR(-20003,
                'El visitante no ha completado el recorrido de esta ruta');
        END IF;
    END IF;

    -- Si evalúa un hito: el visitante debe haber pasado por él
    IF p_nombreH IS NOT NULL THEN
        SELECT COUNT(*) INTO v_cuenta
        FROM pasaPor
        WHERE docIdentidad = p_docIdentidad
          AND nombreH  = p_nombreH
          AND nombreP  = p_nombreP
          AND nombreMH = p_nombreMH
          AND nombreEH = p_nombreEH;

        IF v_cuenta = 0 THEN
            RAISE_APPLICATION_ERROR(-20004,
                'El visitante no ha visitado este hito');
        END IF;
    END IF;

    -- Si llegó aquí, la validación pasó: verificacion = 1
    INSERT INTO Evaluacion (codResena, calificacion, indiceSeguridad, fechaEmision,
                            comentario, verificacion, docIdentidad,
                            nombreR, nombreM, nombreE,
                            nombreH, nombreP, nombreMH, nombreEH)
    VALUES (seq_evaluacion.NEXTVAL, p_calificacion, p_indiceSeguridad, SYSDATE,
            p_comentario, 1, p_docIdentidad,
            p_nombreR, p_nombreM, p_nombreE,
            p_nombreH, p_nombreP, p_nombreMH, p_nombreEH)
    RETURNING codResena INTO p_codResena;
END registrar_evaluacion;
/

-- RF-33: Consultar perfil de visitante, guía, comercio o institución
CREATE OR REPLACE PROCEDURE consultar_perfil_visitante (
    p_docIdentidad IN VARCHAR2, p_resultado OUT SYS_REFCURSOR
) IS
BEGIN
    OPEN p_resultado FOR
        SELECT v.docIdentidad, v.nombres, v.apellidos, v.tlfEmergencia,
               v.gSanguineo, v.paisOrigen, v.idiomaNativo,
               (SELECT LISTAGG(a.valor, ', ') WITHIN GROUP (ORDER BY a.valor)
                  FROM eAccesibilidad a WHERE a.docIdentidad = v.docIdentidad) AS accesibilidad
          FROM Visitante v WHERE v.docIdentidad = p_docIdentidad;
END;
/

CREATE OR REPLACE PROCEDURE consultar_perfil_guia (
    p_codLicencia IN VARCHAR2, p_nroRegistro IN VARCHAR2, p_resultado OUT SYS_REFCURSOR
) IS
BEGIN
    OPEN p_resultado FOR
        SELECT g.codLicencia, g.nroRegistro, g.acreditacion, g.anosTrayectoria, g.tarifa, g.zona,
               (SELECT LISTAGG(e.valor, ', ') WITHIN GROUP (ORDER BY e.valor)
                  FROM especialidades e WHERE e.codLicencia = g.codLicencia AND e.nroRegistro = g.nroRegistro) AS especialidades,
               (SELECT LISTAGG(i.valor, ', ') WITHIN GROUP (ORDER BY i.valor)
                  FROM idiomas i WHERE i.codLicencia = g.codLicencia AND i.nroRegistro = g.nroRegistro) AS idiomas
          FROM Guia g WHERE g.codLicencia = p_codLicencia AND g.nroRegistro = p_nroRegistro;
END;
/

CREATE OR REPLACE PROCEDURE consultar_perfil_comercio (
    p_rifJ IN VARCHAR2, p_resultado OUT SYS_REFCURSOR
) IS
BEGIN
    OPEN p_resultado FOR
        SELECT rifJ, razonSocial, categoria, horario, aforo, nroPSanitario, cuentaBancariaI
          FROM Comercio WHERE rifJ = p_rifJ;
END;
/

CREATE OR REPLACE PROCEDURE consultar_perfil_institucion (
    p_rifI IN VARCHAR2, p_resultado OUT SYS_REFCURSOR
) IS
BEGIN
    OPEN p_resultado FOR
        SELECT rifI, denomOf, nivelTerritorial, nomFuncionario, decretoAP
          FROM Institucion WHERE rifI = p_rifI;
END;
/

CREATE OR REPLACE PROCEDURE buscar_guias (
    p_zona IN VARCHAR2 DEFAULT NULL, p_idioma IN VARCHAR2 DEFAULT NULL,
    p_especialidad IN VARCHAR2 DEFAULT NULL, p_resultado OUT SYS_REFCURSOR
) IS
BEGIN
    OPEN p_resultado FOR
        SELECT g.codLicencia, g.nroRegistro, g.zona, g.tarifa, g.anosTrayectoria
          FROM Guia g
         WHERE (p_zona IS NULL OR g.zona = p_zona)
           AND (p_idioma IS NULL OR EXISTS (
               SELECT 1 FROM idiomas i WHERE i.codLicencia = g.codLicencia AND i.nroRegistro = g.nroRegistro AND i.valor = p_idioma))
           AND (p_especialidad IS NULL OR EXISTS (
               SELECT 1 FROM especialidades e WHERE e.codLicencia = g.codLicencia AND e.nroRegistro = g.nroRegistro AND e.valor = p_especialidad))
         ORDER BY g.tarifa;
END;
/

CREATE OR REPLACE PROCEDURE historial_visitante (
    p_docIdentidad IN VARCHAR2, p_resultado OUT SYS_REFCURSOR
) IS
BEGIN
    OPEN p_resultado FOR
        SELECT 'Credencial' AS tipo, fecha, codCredencial AS detalle FROM CredencialAcceso WHERE docIdentidad = p_docIdentidad
        UNION ALL
        SELECT 'Canje', fechaActivacion, titulo FROM canjea WHERE docIdentidad = p_docIdentidad
        UNION ALL
        SELECT 'Evaluacion', fechaEmision, TO_CHAR(codResena) FROM Evaluacion WHERE docIdentidad = p_docIdentidad
         ORDER BY 2 DESC;
END;
/

-- RF-34: Consultar valoraciones y evaluaciones recibidas de una ruta o hito
CREATE OR REPLACE PROCEDURE consultar_evaluaciones (
    p_nombreR IN VARCHAR2 DEFAULT NULL, p_nombreM IN VARCHAR2 DEFAULT NULL, p_nombreE IN VARCHAR2 DEFAULT NULL,
    p_nombreH IN VARCHAR2 DEFAULT NULL, p_nombreP IN VARCHAR2 DEFAULT NULL,
    p_resumen OUT SYS_REFCURSOR, p_detalle OUT SYS_REFCURSOR
) IS
BEGIN
    OPEN p_resumen FOR
        SELECT COUNT(*) AS total, ROUND(AVG(calificacion), 2) AS promedioCalificacion, ROUND(AVG(indiceSeguridad), 2) AS promedioSeguridad
          FROM Evaluacion
         WHERE (p_nombreR IS NOT NULL AND nombreR = p_nombreR AND nombreM = p_nombreM AND nombreE = p_nombreE)
            OR (p_nombreH IS NOT NULL AND nombreH = p_nombreH AND nombreP = p_nombreP AND nombreMH = p_nombreM AND nombreEH = p_nombreE);

    OPEN p_detalle FOR
        SELECT codResena, calificacion, indiceSeguridad, comentario, fechaEmision
          FROM Evaluacion
         WHERE (p_nombreR IS NOT NULL AND nombreR = p_nombreR AND nombreM = p_nombreM AND nombreE = p_nombreE)
            OR (p_nombreH IS NOT NULL AND nombreH = p_nombreH AND nombreP = p_nombreP AND nombreMH = p_nombreM AND nombreEH = p_nombreE)
         ORDER BY fechaEmision DESC;
END;
/

-- RF-35: Validar credencial y listar experiencias vigentes de una ruta
CREATE OR REPLACE PROCEDURE validar_credencial (
    p_codCredencial IN VARCHAR2, p_autentica OUT NUMBER, p_estado OUT VARCHAR2
) IS
BEGIN
    SELECT estado INTO p_estado FROM CredencialAcceso WHERE codCredencial = p_codCredencial;
    p_autentica := 1;
EXCEPTION
    WHEN NO_DATA_FOUND THEN p_autentica := 0; p_estado := NULL;
END;
/

CREATE OR REPLACE PROCEDURE listar_experiencias_vigentes (
    p_nombreR IN VARCHAR2, p_nombreM IN VARCHAR2, p_nombreE IN VARCHAR2, p_resultado OUT SYS_REFCURSOR
) IS
BEGIN
    OPEN p_resultado FOR
        SELECT titulo, fechaActivacion, descripcion, fechaVencimiento, precioTotal, descuento, cupoMaxParticipantes, codPromocional
          FROM Experiencia
         WHERE nombreR = p_nombreR AND nombreM = p_nombreM AND nombreE = p_nombreE
           AND SYSDATE BETWEEN fechaActivacion AND fechaVencimiento
         ORDER BY fechaVencimiento;
END;
/

-- RF-36: Actualizar datos de actores y cambiar contraseña
CREATE OR REPLACE PROCEDURE actualizar_visitante (
    p_docIdentidad IN VARCHAR2, p_nombres IN VARCHAR2, p_apellidos IN VARCHAR2,
    p_tlfEmergencia IN VARCHAR2, p_gSanguineo IN VARCHAR2, p_paisOrigen IN VARCHAR2, p_idiomaNativo IN VARCHAR2
) IS
BEGIN
    UPDATE Visitante
       SET nombres = p_nombres, apellidos = p_apellidos, tlfEmergencia = p_tlfEmergencia,
           gSanguineo = p_gSanguineo, paisOrigen = p_paisOrigen, idiomaNativo = p_idiomaNativo
     WHERE docIdentidad = p_docIdentidad;
    IF SQL%ROWCOUNT = 0 THEN RAISE_APPLICATION_ERROR(-20010, 'No existe el visitante'); END IF;
END;
/

CREATE OR REPLACE PROCEDURE actualizar_guia (
    p_codLicencia IN VARCHAR2, p_nroRegistro IN VARCHAR2, p_acreditacion IN VARCHAR2,
    p_anosTrayectoria IN NUMBER, p_tarifa IN NUMBER, p_zona IN VARCHAR2
) IS
BEGIN
    UPDATE Guia
       SET acreditacion = p_acreditacion, anosTrayectoria = p_anosTrayectoria, tarifa = p_tarifa, zona = p_zona
     WHERE codLicencia = p_codLicencia AND nroRegistro = p_nroRegistro;
    IF SQL%ROWCOUNT = 0 THEN RAISE_APPLICATION_ERROR(-20011, 'No existe el guía'); END IF;
END;
/

CREATE OR REPLACE PROCEDURE actualizar_comercio (
    p_rifJ IN VARCHAR2, p_razonSocial IN VARCHAR2, p_categoria IN VARCHAR2, p_horario IN VARCHAR2,
    p_aforo IN NUMBER, p_nroPSanitario IN VARCHAR2, p_cuentaBancariaI IN VARCHAR2
) IS
BEGIN
    UPDATE Comercio
       SET razonSocial = p_razonSocial, categoria = p_categoria, horario = p_horario,
           aforo = p_aforo, nroPSanitario = p_nroPSanitario, cuentaBancariaI = p_cuentaBancariaI
     WHERE rifJ = p_rifJ;
    IF SQL%ROWCOUNT = 0 THEN RAISE_APPLICATION_ERROR(-20012, 'No existe el comercio'); END IF;
END;
/

CREATE OR REPLACE PROCEDURE actualizar_institucion (
    p_rifI IN VARCHAR2, p_denomOf IN VARCHAR2, p_nivelTerritorial IN VARCHAR2,
    p_nomFuncionario IN VARCHAR2, p_decretoAP IN VARCHAR2
) IS
BEGIN
    UPDATE Institucion
       SET denomOf = p_denomOf, nivelTerritorial = p_nivelTerritorial, nomFuncionario = p_nomFuncionario, decretoAP = p_decretoAP
     WHERE rifI = p_rifI;
    IF SQL%ROWCOUNT = 0 THEN RAISE_APPLICATION_ERROR(-20013, 'No existe la institución'); END IF;
END;
/

CREATE OR REPLACE PROCEDURE cambiar_contrasena (
    p_idUsuario IN NUMBER, p_contrasenaActual IN VARCHAR2, p_contrasenaNueva IN VARCHAR2
) IS
BEGIN
    UPDATE Usuario SET contrasena = p_contrasenaNueva WHERE id = p_idUsuario AND contrasena = p_contrasenaActual;
    IF SQL%ROWCOUNT = 0 THEN RAISE_APPLICATION_ERROR(-20014, 'Usuario o contraseña actual incorrectos'); END IF;
END;
/

-- RF-37: Editar o desactivar experiencia; canjear o cancelar una credencial
CREATE OR REPLACE PROCEDURE editar_experiencia (
    p_titulo IN VARCHAR2, p_fechaActivacion IN DATE, p_descripcion IN VARCHAR2, p_fechaVencimiento IN DATE,
    p_precioTotal IN NUMBER, p_descuento IN NUMBER, p_cupoMaxParticipantes IN NUMBER, p_codPromocional IN VARCHAR2
) IS
BEGIN
    UPDATE Experiencia
       SET descripcion = p_descripcion, fechaVencimiento = p_fechaVencimiento, precioTotal = p_precioTotal,
           descuento = p_descuento, cupoMaxParticipantes = p_cupoMaxParticipantes, codPromocional = p_codPromocional
     WHERE titulo = p_titulo AND fechaActivacion = p_fechaActivacion;
    IF SQL%ROWCOUNT = 0 THEN RAISE_APPLICATION_ERROR(-20015, 'No existe la experiencia'); END IF;
END;


CREATE OR REPLACE PROCEDURE desactivar_experiencia (
    p_titulo IN VARCHAR2, p_fechaActivacion IN DATE
) IS
BEGIN
    UPDATE Experiencia
       SET fechaVencimiento = GREATEST(fechaActivacion, SYSDATE - (1/86400))
     WHERE titulo = p_titulo AND fechaActivacion = p_fechaActivacion;
    IF SQL%ROWCOUNT = 0 THEN RAISE_APPLICATION_ERROR(-20015, 'No existe la experiencia'); END IF;
END;
/

CREATE OR REPLACE PROCEDURE canjear_credencial (p_codCredencial IN VARCHAR2) IS
    v_estado      CredencialAcceso.estado%TYPE;
    v_nombreH     CredencialAcceso.nombreH%TYPE;
    v_nombreP     CredencialAcceso.nombreP%TYPE;
    v_nombreMH    CredencialAcceso.nombreMH%TYPE;
    v_nombreEH    CredencialAcceso.nombreEH%TYPE;
    v_libreAcceso Hito.libreAcceso%TYPE;
    v_dia         VARCHAR2(15);
    v_cuenta      NUMBER;
BEGIN
    SELECT estado, nombreH, nombreP, nombreMH, nombreEH
      INTO v_estado, v_nombreH, v_nombreP, v_nombreMH, v_nombreEH
      FROM CredencialAcceso WHERE codCredencial = p_codCredencial FOR UPDATE;

    IF v_estado <> 'emitido' THEN
        RAISE_APPLICATION_ERROR(-20017, 'No se puede canjear en estado: ' || v_estado);
    END IF;

    IF v_nombreH IS NOT NULL THEN
        SELECT libreAcceso INTO v_libreAcceso
          FROM Hito WHERE nombreH = v_nombreH AND nombreP = v_nombreP AND nombreM = v_nombreMH AND nombreE = v_nombreEH;

        -- Solo exige horario si libreAcceso es falso (0)
        IF v_libreAcceso = 0 THEN
            v_dia := CASE TO_CHAR(SYSDATE, 'DY', 'NLS_DATE_LANGUAGE=ENGLISH')
                         WHEN 'MON' THEN 'Lunes' WHEN 'TUE' THEN 'Martes' WHEN 'WED' THEN 'Miercoles'
                         WHEN 'THU' THEN 'Jueves' WHEN 'FRI' THEN 'Viernes' WHEN 'SAT' THEN 'Sabado' ELSE 'Domingo'
                     END;
            SELECT COUNT(*) INTO v_cuenta FROM Horario
             WHERE nombreH = v_nombreH AND nombreP = v_nombreP AND nombreM = v_nombreMH AND nombreE = v_nombreEH
               AND dia = v_dia AND TO_CHAR(SYSDATE, 'HH24:MI') BETWEEN horaApertura AND horaCierre;
            IF v_cuenta = 0 THEN RAISE_APPLICATION_ERROR(-20018, 'Fuera del horario autorizado del hito'); END IF;
        END IF;
    END IF;

    UPDATE CredencialAcceso SET estado = 'canjeado' WHERE codCredencial = p_codCredencial;
EXCEPTION
    WHEN NO_DATA_FOUND THEN RAISE_APPLICATION_ERROR(-20016, 'No existe la credencial');
END;
/

CREATE OR REPLACE PROCEDURE cancelar_credencial (p_codCredencial IN VARCHAR2) IS
BEGIN
    UPDATE CredencialAcceso SET estado = 'cancelado' WHERE codCredencial = p_codCredencial AND estado = 'emitido';
    IF SQL%ROWCOUNT = 0 THEN RAISE_APPLICATION_ERROR(-20019, 'Credencial inexistente o no está en estado emitido'); END IF;
END;
/

-- RF-38: Editar una evaluación propia
CREATE OR REPLACE PROCEDURE editar_evaluacion (
    p_codResena IN NUMBER, p_docIdentidad IN VARCHAR2,
    p_calificacion IN NUMBER, p_indiceSeguridad IN NUMBER, p_comentario IN VARCHAR2
) IS
BEGIN
    UPDATE Evaluacion
       SET calificacion = p_calificacion, indiceSeguridad = p_indiceSeguridad, comentario = p_comentario
     WHERE codResena = p_codResena AND docIdentidad = p_docIdentidad;
    IF SQL%ROWCOUNT = 0 THEN RAISE_APPLICATION_ERROR(-20021, 'Evaluación inexistente o no pertenece al visitante'); END IF;
END;
/

-- RF-39: Dar de baja un usuario y retirar experiencias vencidasS
CREATE OR REPLACE PROCEDURE dar_baja_usuario (p_idUsuario IN NUMBER) IS
BEGIN
    DELETE FROM Usuario WHERE id = p_idUsuario;
    IF SQL%ROWCOUNT = 0 THEN RAISE_APPLICATION_ERROR(-20030, 'No existe el usuario'); END IF;
END;
/

CREATE OR REPLACE PROCEDURE retirar_experiencias_vencidas (p_retiradas OUT NUMBER) IS
BEGIN
    DELETE FROM Experiencia WHERE fechaVencimiento < SYSDATE;
    p_retiradas := SQL%ROWCOUNT;
END;
/

CREATE OR REPLACE PROCEDURE eliminar_evaluacion (p_codResena IN NUMBER) IS
BEGIN
    DELETE FROM Evaluacion WHERE codResena = p_codResena;
    IF SQL%ROWCOUNT = 0 THEN RAISE_APPLICATION_ERROR(-20034, 'No existe la evaluación'); END IF;
END;
/





-- ==================== ARCHIVO: 04_funciones_m1.sql ====================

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

-- ==================== ARCHIVO: 04_funciones_m2.sql ====================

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

-- ==================== ARCHIVO: 05_datos_m1.sql ====================

-- =====================================================================
-- RutasVenezuela - MODULO 1: Hitos, Territorio y Realidad Aumentada
-- Responsable: Juan Gonzalez
-- Script 5: Carga inicial de datos de prueba (M1) - Version ampliada
-- =====================================================================

-- Limpieza previa de datos de M1
ALTER TRIGGER trg_parroquia_min_municipio DISABLE;
ALTER TRIGGER trg_municipio_min_estado DISABLE;
ALTER TRIGGER trg_essede_min_hito DISABLE;

-- Limpieza defensiva de referencias de M2 hacia Hito/territorio de M1.
-- Se borran primero las tablas hijas para no depender del orden de cascada:
--   - Recorrido -> Ruta no tiene ON DELETE CASCADE.
--   - AllegadaA -> Hito no tiene ON DELETE CASCADE.
--   - Incidencia -> Hito no tiene ON DELETE CASCADE (solo filas con hito).
-- Se tolera ORA-00942 para poder correr este script antes de crear M2/M3.
--
-- Horario, Pertenece y PuntoAnclaje no se borran aqui: caen por ON DELETE
-- CASCADE al borrar Hito. Pertenece no debe borrarse antes de Hito porque
-- trg_pertenece_min_categoria exige que todo hito conserve una categoria.
DECLARE
    TYPE t_sentencias IS TABLE OF VARCHAR2(4000);
    v_sentencias t_sentencias := t_sentencias(
        'DELETE FROM Incidencia WHERE nombreH IS NOT NULL',
        'DELETE FROM AllegadaA',
        'DELETE FROM SeConformaPor',
        'DELETE FROM Recorrido',
        'DELETE FROM Ruta'
    );
BEGIN
    FOR i IN v_sentencias.FIRST .. v_sentencias.LAST LOOP
        BEGIN
            EXECUTE IMMEDIATE v_sentencias(i);
        EXCEPTION
            WHEN OTHERS THEN
            IF SQLCODE != -942 THEN RAISE; END IF;  -- ORA-00942: tabla no existe
        END;
    END LOOP;
END;
/

-- Eventos y sedes (M1). Se borran antes de Hito para no dejar referencias.
DELETE FROM esSedeDe;
DELETE FROM Evento;

-- Horario, Pertenece y PuntoAnclaje se limpian por cascada desde Hito.
DELETE FROM Hito;
DELETE FROM Categoria;
DELETE FROM Parroquia;
DELETE FROM Municipio;
DELETE FROM Estado;

ALTER TRIGGER trg_parroquia_min_municipio ENABLE;
ALTER TRIGGER trg_municipio_min_estado ENABLE;
ALTER TRIGGER trg_essede_min_hito ENABLE;

-- 1. ESTADOS
INSERT INTO Estado (nombreE) 
    VALUES ('Distrito Capital');
INSERT INTO Estado (nombreE) 
    VALUES ('Miranda');
INSERT INTO Estado (nombreE) 
    VALUES ('Merida');
INSERT INTO Estado (nombreE) 
    VALUES ('Nueva Esparta');
INSERT INTO Estado (nombreE) 
    VALUES ('Bolivar');
INSERT INTO Estado (nombreE) 
    VALUES ('Falcon');
INSERT INTO Estado (nombreE) 
    VALUES ('Zulia');
INSERT INTO Estado (nombreE) 
    VALUES ('Lara');
INSERT INTO Estado (nombreE) 
    VALUES ('Carabobo');
INSERT INTO Estado (nombreE) 
    VALUES ('Aragua');
INSERT INTO Estado (nombreE) 
    VALUES ('Anzoategui');
INSERT INTO Estado (nombreE) 
    VALUES ('Tachira');

-- 2. MUNICIPIOS (Incluye homonimos Libertador y Sucre en distintos estados)
INSERT INTO Municipio (nombreM, nombreE) 
    VALUES ('Libertador', 'Distrito Capital');
INSERT INTO Municipio (nombreM, nombreE) 
    VALUES ('Chacao', 'Miranda');
INSERT INTO Municipio (nombreM, nombreE) 
    VALUES ('Sucre', 'Miranda');
INSERT INTO Municipio (nombreM, nombreE) 
    VALUES ('El Hatillo', 'Miranda');
INSERT INTO Municipio (nombreM, nombreE) 
    VALUES ('Libertador', 'Merida');
INSERT INTO Municipio (nombreM, nombreE) 
    VALUES ('Santos Marquina', 'Merida');
INSERT INTO Municipio (nombreM, nombreE) 
    VALUES ('Arismendi', 'Nueva Esparta');
INSERT INTO Municipio (nombreM, nombreE) 
    VALUES ('Maneiro', 'Nueva Esparta');
INSERT INTO Municipio (nombreM, nombreE) 
    VALUES ('Angostura del Orinoco', 'Bolivar');
INSERT INTO Municipio (nombreM, nombreE) 
    VALUES ('Gran Sabana', 'Bolivar');
INSERT INTO Municipio (nombreM, nombreE) 
    VALUES ('Miranda', 'Falcon');
INSERT INTO Municipio (nombreM, nombreE) 
    VALUES ('Sucre', 'Zulia');
INSERT INTO Municipio (nombreM, nombreE) 
    VALUES ('Iribarren', 'Lara');
INSERT INTO Municipio (nombreM, nombreE) 
    VALUES ('Palavecino', 'Lara');
INSERT INTO Municipio (nombreM, nombreE) 
    VALUES ('Jimenez', 'Lara');
INSERT INTO Municipio (nombreM, nombreE) 
    VALUES ('Valencia', 'Carabobo');
INSERT INTO Municipio (nombreM, nombreE) 
    VALUES ('Naguanagua', 'Carabobo');
INSERT INTO Municipio (nombreM, nombreE) 
    VALUES ('Puerto Cabello', 'Carabobo');
INSERT INTO Municipio (nombreM, nombreE) 
    VALUES ('Girardot', 'Aragua');
INSERT INTO Municipio (nombreM, nombreE) 
    VALUES ('Mario Briceno Iragorry', 'Aragua');
INSERT INTO Municipio (nombreM, nombreE) 
    VALUES ('Simon Bolivar', 'Anzoategui');
INSERT INTO Municipio (nombreM, nombreE) 
    VALUES ('Diego Bautista Urbaneja', 'Anzoategui');
INSERT INTO Municipio (nombreM, nombreE) 
    VALUES ('San Cristobal', 'Tachira');
INSERT INTO Municipio (nombreM, nombreE) 
    VALUES ('Cardenas', 'Tachira');
INSERT INTO Municipio (nombreM, nombreE) 
    VALUES ('Baruta', 'Miranda');
INSERT INTO Municipio (nombreM, nombreE) 
    VALUES ('Guaicaipuro', 'Miranda');
INSERT INTO Municipio (nombreM, nombreE) 
    VALUES ('Los Taques', 'Falcon');

-- 3. PARROQUIAS (Incluye homonimas San Jose y Catedral en distintos estados)
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('Catedral', 'Libertador', 'Distrito Capital');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('Altagracia', 'Libertador', 'Distrito Capital');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('San Jose', 'Libertador', 'Distrito Capital');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('Santa Teresa', 'Libertador', 'Distrito Capital');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('San Agustin', 'Libertador', 'Distrito Capital');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('Chacao', 'Chacao', 'Miranda');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('Petare', 'Sucre', 'Miranda');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('Santa Rosalia de Palermo', 'El Hatillo', 'Miranda');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('El Sagrario', 'Libertador', 'Merida');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('Mucuruba', 'Santos Marquina', 'Merida');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('La Asuncion', 'Arismendi', 'Nueva Esparta');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('Pampatar', 'Maneiro', 'Nueva Esparta');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('Catedral', 'Angostura del Orinoco', 'Bolivar');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('Santa Elena de Uairen', 'Gran Sabana', 'Bolivar');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('Santa Ana', 'Miranda', 'Falcon');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('San Jose', 'Sucre', 'Zulia');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('Candelaria', 'Libertador', 'Distrito Capital');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('El Recreo', 'Libertador', 'Distrito Capital');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('San Pedro', 'Libertador', 'Distrito Capital');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('La Pastora', 'Libertador', 'Distrito Capital');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('Nuestra Senora del Rosario de Baruta', 'Baruta', 'Miranda');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('Los Teques', 'Guaicaipuro', 'Miranda');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('Leoncio Martinez', 'Sucre', 'Miranda');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('Catedral', 'Iribarren', 'Lara');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('Concepcion', 'Iribarren', 'Lara');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('Santa Rosa', 'Iribarren', 'Lara');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('Cabudare', 'Palavecino', 'Lara');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('Juan Bautista Rodriguez', 'Jimenez', 'Lara');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('Catedral', 'Valencia', 'Carabobo');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('San Jose', 'Valencia', 'Carabobo');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('San Blas', 'Valencia', 'Carabobo');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('Naguanagua', 'Naguanagua', 'Carabobo');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('Urbana San Jose', 'Puerto Cabello', 'Carabobo');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('Pedro Maria Freites', 'Girardot', 'Aragua');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('Los Tacarigua', 'Girardot', 'Aragua');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('El Limon', 'Mario Briceno Iragorry', 'Aragua');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('El Carmen', 'Simon Bolivar', 'Anzoategui');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('Lecheria', 'Diego Bautista Urbaneja', 'Anzoategui');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('La Concordia', 'San Cristobal', 'Tachira');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('San Juan Bautista', 'San Cristobal', 'Tachira');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('T?riba', 'Cardenas', 'Tachira');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('Canaima', 'Gran Sabana', 'Bolivar');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('Agua Verde', 'Maneiro', 'Nueva Esparta');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('Jadacaquiva', 'Miranda', 'Falcon');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('Judibana', 'Los Taques', 'Falcon');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('Domingo Pena', 'Libertador', 'Merida');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('Milla', 'Libertador', 'Merida');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('Caracciolo Parra Perez', 'Libertador', 'Merida');
INSERT INTO Parroquia (nombreP, nombreM, nombreE) 
    VALUES ('Los Nevados', 'Libertador', 'Merida');

-- 4. CATEGORIAS
INSERT INTO Categoria (nombreC) 
    VALUES ('Monumento Historico');
INSERT INTO Categoria (nombreC) 
    VALUES ('Museo y Arte');
INSERT INTO Categoria (nombreC) 
    VALUES ('Plaza y Espacio Urbano');
INSERT INTO Categoria (nombreC) 
    VALUES ('Patrimonio Natural');
INSERT INTO Categoria (nombreC) 
    VALUES ('Arquitectura Colonial');
INSERT INTO Categoria (nombreC) 
    VALUES ('Mirador Panoramico');
INSERT INTO Categoria (nombreC) 
    VALUES ('Gastronomia y Mercado');
INSERT INTO Categoria (nombreC) 
    VALUES ('Fortificacion Militar');
INSERT INTO Categoria (nombreC) 
    VALUES ('Religioso');
-- 5. HITOS
INSERT INTO Hito 
    VALUES ('Plaza Bolivar de Caracas', 'Catedral', 'Libertador', 'Distrito Capital', 'disponible', 'S', 10.506064, -66.914639, 922.00);
INSERT INTO Hito 
    VALUES ('Panteon Nacional', 'Altagracia', 'Libertador', 'Distrito Capital', 'disponible', 'N', 10.511944, -66.912222, 945.00);
INSERT INTO Hito 
    VALUES ('Casa Natal del Libertador', 'Catedral', 'Libertador', 'Distrito Capital', 'disponible', 'N', 10.504722, -66.913056, 920.00);
INSERT INTO Hito 
    VALUES ('Teatro Municipal de Caracas', 'Santa Teresa', 'Libertador', 'Distrito Capital', 'en restauracion', 'N', 10.501667, -66.917500, 912.00);
INSERT INTO Hito 
    VALUES ('Museo de Bellas Artes', 'San Agustin', 'Libertador', 'Distrito Capital', 'disponible', 'N', 10.500833, -66.896944, 895.00);
INSERT INTO Hito 
    VALUES ('Galeria de Arte Nivel Planta Baja', 'San Jose', 'Libertador', 'Distrito Capital', 'disponible', 'N', 10.508200, -66.905100, 930.00);
INSERT INTO Hito 
    VALUES ('Mirador Urbano Nivel Terraza', 'San Jose', 'Libertador', 'Distrito Capital', 'disponible', 'N', 10.508200, -66.905100, 1085.00);
INSERT INTO Hito 
    VALUES ('Antiguo Mercado de San Jose', 'San Jose', 'Libertador', 'Distrito Capital', 'cerrado permanentemente', 'N', 10.509100, -66.906400, 932.00);
INSERT INTO Hito 
    VALUES ('Parque Generalisimo Francisco de Miranda', 'Chacao', 'Chacao', 'Miranda', 'disponible', 'N', 10.496389, -66.843056, 865.00);
INSERT INTO Hito 
    VALUES ('Centro Historico de Petare', 'Petare', 'Sucre', 'Miranda', 'disponible', 'S', 10.478333, -66.805833, 845.00);
INSERT INTO Hito 
    VALUES ('Plaza Bolivar de El Hatillo', 'Santa Rosalia de Palermo', 'El Hatillo', 'Miranda', 'disponible', 'S', 10.423889, -66.825833, 1140.00);
INSERT INTO Hito 
    VALUES ('Catedral Basilica Menor de Merida', 'El Sagrario', 'Libertador', 'Merida', 'disponible', 'N', 8.597500, -71.143611, 1630.00);
INSERT INTO Hito 
    VALUES ('Estacion Pico Espejo Mukumbari', 'Mucuruba', 'Santos Marquina', 'Merida', 'clausurado temporalmente', 'N', 8.545833, -71.050278, 4765.00);
INSERT INTO Hito 
    VALUES ('Castillo San Carlos de Borromeo', 'Pampatar', 'Maneiro', 'Nueva Esparta', 'disponible', 'N', 10.996944, -63.796389, 12.00);
INSERT INTO Hito 
    VALUES ('Castillo Santa Rosa', 'La Asuncion', 'Arismendi', 'Nueva Esparta', 'disponible', 'N', 11.036389, -63.865278, 125.00);
INSERT INTO Hito 
    VALUES ('Casa del Congreso de Angostura', 'Catedral', 'Angostura del Orinoco', 'Bolivar', 'disponible', 'N', 8.144722, -63.549167, 54.00);
INSERT INTO Hito 
    VALUES ('Salto Kama Meru', 'Santa Elena de Uairen', 'Gran Sabana', 'Bolivar', 'disponible', 'S', 5.424167, -61.216389, 1080.00);
INSERT INTO Hito 
    VALUES ('Centro Historico de Coro', 'Santa Ana', 'Miranda', 'Falcon', 'disponible', 'S', 11.404444, -69.673333, 21.00);
INSERT INTO Hito 
    VALUES ('Muelle Turistico de Bobures', 'San Jose', 'Sucre', 'Zulia', 'disponible', 'S', 9.243056, -71.178333, 4.00);
INSERT INTO Hito 
    VALUES ('Plaza Venezuela', 'El Recreo', 'Libertador', 'Distrito Capital', 'disponible', 'S', 10.497222, -66.884722, 890.00);
INSERT INTO Hito 
    VALUES ('Cuartel de la Montana', 'San Pedro', 'Libertador', 'Distrito Capital', 'disponible', 'N', 10.506389, -66.925556, 940.00);
INSERT INTO Hito 
    VALUES ('Palacio de las Academias', 'Catedral', 'Libertador', 'Distrito Capital', 'disponible', 'N', 10.505833, -66.914167, 920.00);
INSERT INTO Hito 
    VALUES ('Museo de Arte Contemporaneo', 'San Agustin', 'Libertador', 'Distrito Capital', 'en restauracion', 'N', 10.498889, -66.900000, 895.00);
INSERT INTO Hito 
    VALUES ('Jardin Botanico de Caracas', 'San Pedro', 'Libertador', 'Distrito Capital', 'disponible', 'N', 10.492500, -66.888889, 870.00);
INSERT INTO Hito 
    VALUES ('El Calvario Parque Ezequiel Zamora', 'La Pastora', 'Libertador', 'Distrito Capital', 'disponible', 'S', 10.508333, -66.923333, 980.00);
INSERT INTO Hito 
    VALUES ('Bas?lica de Santa Teresa', 'Santa Teresa', 'Libertador', 'Distrito Capital', 'disponible', 'N', 10.503611, -66.916944, 915.00);
INSERT INTO Hito 
    VALUES ('Hacienda La Trinidad Parque Cultural', 'Nuestra Senora del Rosario de Baruta', 'Baruta', 'Miranda', 'disponible', 'N', 10.433889, -66.864167, 980.00);
INSERT INTO Hito 
    VALUES ('Pueblo de Los Teques', 'Los Teques', 'Guaicaipuro', 'Miranda', 'disponible', 'S', 10.344167, -67.043056, 1169.00);
INSERT INTO Hito 
    VALUES ('Plaza Bolivar de Chacao', 'Chacao', 'Chacao', 'Miranda', 'disponible', 'S', 10.496111, -66.853333, 865.00);
INSERT INTO Hito 
    VALUES ('Centro de Arte Los Galpones', 'Leoncio Martinez', 'Sucre', 'Miranda', 'en restauracion', 'N', 10.487222, -66.828611, 860.00);
INSERT INTO Hito 
    VALUES ('Teleferico de Merida Mukumbari', 'Domingo Pena', 'Libertador', 'Merida', 'disponible', 'N', 8.592500, -71.150833, 1635.00);
INSERT INTO Hito 
    VALUES ('Plaza Bolivar de Merida', 'El Sagrario', 'Libertador', 'Merida', 'disponible', 'S', 8.597222, -71.144722, 1630.00);
INSERT INTO Hito 
    VALUES ('Mercado Principal de Merida', 'Milla', 'Libertador', 'Merida', 'disponible', 'N', 8.596389, -71.148056, 1625.00);
INSERT INTO Hito 
    VALUES ('Parque Nacional Sierra Nevada', 'Mucuruba', 'Santos Marquina', 'Merida', 'disponible', 'S', 8.560000, -71.060000, 3500.00);
INSERT INTO Hito 
    VALUES ('Pueblo de Los Nevados', 'Los Nevados', 'Libertador', 'Merida', 'clausurado temporalmente', 'S', 8.468611, -71.071389, 2710.00);
INSERT INTO Hito 
    VALUES ('Jardin Botanico de Merida', 'Caracciolo Parra Perez', 'Libertador', 'Merida', 'clausurado temporalmente', 'N', 8.625000, -71.153333, 1700.00);
INSERT INTO Hito 
    VALUES ('Catedral de Barquisimeto', 'Catedral', 'Iribarren', 'Lara', 'disponible', 'N', 10.073889, -69.322778, 566.00);
INSERT INTO Hito 
    VALUES ('Monumento al Sol Naciente', 'Concepcion', 'Iribarren', 'Lara', 'disponible', 'S', 10.067778, -69.318889, 565.00);
INSERT INTO Hito 
    VALUES ('Museo de Barquisimeto', 'Santa Rosa', 'Iribarren', 'Lara', 'en restauracion', 'N', 10.064167, -69.320556, 564.00);
INSERT INTO Hito 
    VALUES ('Flor de Venezuela', 'Concepcion', 'Iribarren', 'Lara', 'en restauracion', 'N', 10.069722, -69.285556, 570.00);
INSERT INTO Hito 
    VALUES ('Parque Zoologico y Botanico Bararida', 'Concepcion', 'Iribarren', 'Lara', 'cerrado permanentemente', 'N', 10.071389, -69.294444, 568.00);
INSERT INTO Hito 
    VALUES ('Iglesia de Santa Rosa', 'Santa Rosa', 'Iribarren', 'Lara', 'disponible', 'S', 10.063889, -69.321667, 564.00);
INSERT INTO Hito 
    VALUES ('Plaza Bolivar de Cabudare', 'Cabudare', 'Palavecino', 'Lara', 'disponible', 'S', 10.030556, -69.261111, 500.00);
INSERT INTO Hito 
    VALUES ('Monumento a la Batalla de Quibor', 'Juan Bautista Rodriguez', 'Jimenez', 'Lara', 'disponible', 'S', 9.928333, -69.620556, 650.00);
INSERT INTO Hito 
    VALUES ('Campo de Carabobo', 'San Blas', 'Valencia', 'Carabobo', 'disponible', 'N', 10.006389, -68.173889, 480.00);
INSERT INTO Hito 
    VALUES ('Plaza Bolivar de Valencia', 'Catedral', 'Valencia', 'Carabobo', 'disponible', 'S', 10.180556, -68.003889, 478.00);
INSERT INTO Hito 
    VALUES ('Casa de la Cultura de Valencia', 'San Jose', 'Valencia', 'Carabobo', 'clausurado temporalmente', 'N', 10.181389, -68.002778, 478.00);
INSERT INTO Hito 
    VALUES ('Teatro Municipal de Valencia', 'Catedral', 'Valencia', 'Carabobo', 'en restauracion', 'N', 10.179722, -68.005000, 478.00);
INSERT INTO Hito 
    VALUES ('Fortin Solano', 'Urbana San Jose', 'Puerto Cabello', 'Carabobo', 'disponible', 'N', 10.463889, -68.012778, 180.00);
INSERT INTO Hito 
    VALUES ('Calle de los Lanceros', 'Urbana San Jose', 'Puerto Cabello', 'Carabobo', 'disponible', 'S', 10.473333, -68.015556, 5.00);
INSERT INTO Hito 
    VALUES ('Parque Negra Hipolita', 'Naguanagua', 'Naguanagua', 'Carabobo', 'disponible', 'S', 10.256944, -68.013889, 497.00);
INSERT INTO Hito 
    VALUES ('Mausoleo del Libertador en Maracay', 'Pedro Maria Freites', 'Girardot', 'Aragua', 'disponible', 'N', 10.246389, -67.596111, 445.00);
INSERT INTO Hito 
    VALUES ('Plaza Bolivar de Maracay', 'Pedro Maria Freites', 'Girardot', 'Aragua', 'disponible', 'S', 10.246944, -67.595833, 445.00);
INSERT INTO Hito 
    VALUES ('Museo Aeronautico de Maracay', 'Los Tacarigua', 'Girardot', 'Aragua', 'cerrado permanentemente', 'N', 10.252778, -67.603889, 442.00);
INSERT INTO Hito 
    VALUES ('Colonia Tovar Centro Historico', 'El Limon', 'Mario Briceno Iragorry', 'Aragua', 'disponible', 'S', 10.405833, -67.289444, 1800.00);
INSERT INTO Hito 
    VALUES ('Casa Fuerte de Barcelona', 'El Carmen', 'Simon Bolivar', 'Anzoategui', 'disponible', 'N', 10.136667, -64.686111, 10.00);
INSERT INTO Hito 
    VALUES ('Puente Angostura Historico', 'El Carmen', 'Simon Bolivar', 'Anzoategui', 'clausurado temporalmente', 'S', 8.145556, -63.543889, 50.00);
INSERT INTO Hito 
    VALUES ('Playa Mansa de Lecheria', 'Lecheria', 'Diego Bautista Urbaneja', 'Anzoategui', 'disponible', 'S', 10.197222, -64.692778, 2.00);
INSERT INTO Hito 
    VALUES ('Plaza Bolivar de San Cristobal', 'La Concordia', 'San Cristobal', 'Tachira', 'disponible', 'S', 7.766944, -72.225000, 825.00);
INSERT INTO Hito 
    VALUES ('Catedral de San Cristobal', 'La Concordia', 'San Cristobal', 'Tachira', 'disponible', 'N', 7.767500, -72.224444, 825.00);
INSERT INTO Hito 
    VALUES ('Puente Libertador', 'San Juan Bautista', 'San Cristobal', 'Tachira', 'disponible', 'S', 7.771111, -72.230000, 820.00);
INSERT INTO Hito 
    VALUES ('Basilica de Nuestra Senora de la Consolacion', 'T?riba', 'Cardenas', 'Tachira', 'disponible', 'N', 7.818611, -72.226389, 860.00);
INSERT INTO Hito 
    VALUES ('Cerro Santa Ana Paraguan?', 'Santa Ana', 'Miranda', 'Falcon', 'disponible', 'S', 11.816944, -69.949444, 830.00);
INSERT INTO Hito 
    VALUES ('Playa El Agua', 'Agua Verde', 'Maneiro', 'Nueva Esparta', 'disponible', 'S', 11.145556, -63.863333, 3.00);
INSERT INTO Hito 
    VALUES ('Laguna de Canaima', 'Canaima', 'Gran Sabana', 'Bolivar', 'disponible', 'S', 6.241389, -62.850833, 400.00);
INSERT INTO Hito 
    VALUES ('Salto Angel Mirador', 'Canaima', 'Gran Sabana', 'Bolivar', 'cerrado permanentemente', 'S', 5.967500, -62.535556, 979.00);
INSERT INTO Hito 
    VALUES ('Monumento Natural M?danos de Coro', 'Judibana', 'Los Taques', 'Falcon', 'disponible', 'S', 11.456111, -69.683056, 10.00);
-- 6. PERTENECE (Todo hito tiene al menos 1 categoria)
INSERT INTO Pertenece 
    VALUES ('Plaza Bolivar de Caracas', 'Catedral', 'Libertador', 'Distrito Capital', 'Plaza y Espacio Urbano');
INSERT INTO Pertenece 
    VALUES ('Plaza Bolivar de Caracas', 'Catedral', 'Libertador', 'Distrito Capital', 'Monumento Historico');
INSERT INTO Pertenece 
    VALUES ('Panteon Nacional', 'Altagracia', 'Libertador', 'Distrito Capital', 'Monumento Historico');
INSERT INTO Pertenece 
    VALUES ('Casa Natal del Libertador', 'Catedral', 'Libertador', 'Distrito Capital', 'Museo y Arte');
INSERT INTO Pertenece 
    VALUES ('Casa Natal del Libertador', 'Catedral', 'Libertador', 'Distrito Capital', 'Arquitectura Colonial');
INSERT INTO Pertenece 
    VALUES ('Teatro Municipal de Caracas', 'Santa Teresa', 'Libertador', 'Distrito Capital', 'Monumento Historico');
INSERT INTO Pertenece 
    VALUES ('Teatro Municipal de Caracas', 'Santa Teresa', 'Libertador', 'Distrito Capital', 'Museo y Arte');
INSERT INTO Pertenece 
    VALUES ('Museo de Bellas Artes', 'San Agustin', 'Libertador', 'Distrito Capital', 'Museo y Arte');
INSERT INTO Pertenece 
    VALUES ('Galeria de Arte Nivel Planta Baja', 'San Jose', 'Libertador', 'Distrito Capital', 'Museo y Arte');
INSERT INTO Pertenece 
    VALUES ('Mirador Urbano Nivel Terraza', 'San Jose', 'Libertador', 'Distrito Capital', 'Mirador Panoramico');
INSERT INTO Pertenece 
    VALUES ('Antiguo Mercado de San Jose', 'San Jose', 'Libertador', 'Distrito Capital', 'Gastronomia y Mercado');
INSERT INTO Pertenece 
    VALUES ('Parque Generalisimo Francisco de Miranda', 'Chacao', 'Chacao', 'Miranda', 'Patrimonio Natural');
INSERT INTO Pertenece 
    VALUES ('Parque Generalisimo Francisco de Miranda', 'Chacao', 'Chacao', 'Miranda', 'Plaza y Espacio Urbano');
INSERT INTO Pertenece 
    VALUES ('Centro Historico de Petare', 'Petare', 'Sucre', 'Miranda', 'Arquitectura Colonial');
INSERT INTO Pertenece 
    VALUES ('Centro Historico de Petare', 'Petare', 'Sucre', 'Miranda', 'Gastronomia y Mercado');
INSERT INTO Pertenece 
    VALUES ('Plaza Bolivar de El Hatillo', 'Santa Rosalia de Palermo', 'El Hatillo', 'Miranda', 'Plaza y Espacio Urbano');
INSERT INTO Pertenece 
    VALUES ('Plaza Bolivar de El Hatillo', 'Santa Rosalia de Palermo', 'El Hatillo', 'Miranda', 'Arquitectura Colonial');
INSERT INTO Pertenece 
    VALUES ('Catedral Basilica Menor de Merida', 'El Sagrario', 'Libertador', 'Merida', 'Monumento Historico');
INSERT INTO Pertenece 
    VALUES ('Catedral Basilica Menor de Merida', 'El Sagrario', 'Libertador', 'Merida', 'Arquitectura Colonial');
INSERT INTO Pertenece 
    VALUES ('Estacion Pico Espejo Mukumbari', 'Mucuruba', 'Santos Marquina', 'Merida', 'Mirador Panoramico');
INSERT INTO Pertenece 
    VALUES ('Estacion Pico Espejo Mukumbari', 'Mucuruba', 'Santos Marquina', 'Merida', 'Patrimonio Natural');
INSERT INTO Pertenece 
    VALUES ('Castillo San Carlos de Borromeo', 'Pampatar', 'Maneiro', 'Nueva Esparta', 'Monumento Historico');
INSERT INTO Pertenece 
    VALUES ('Castillo San Carlos de Borromeo', 'Pampatar', 'Maneiro', 'Nueva Esparta', 'Arquitectura Colonial');
INSERT INTO Pertenece 
    VALUES ('Castillo Santa Rosa', 'La Asuncion', 'Arismendi', 'Nueva Esparta', 'Monumento Historico');
INSERT INTO Pertenece 
    VALUES ('Castillo Santa Rosa', 'La Asuncion', 'Arismendi', 'Nueva Esparta', 'Mirador Panoramico');
INSERT INTO Pertenece 
    VALUES ('Casa del Congreso de Angostura', 'Catedral', 'Angostura del Orinoco', 'Bolivar', 'Monumento Historico');
INSERT INTO Pertenece 
    VALUES ('Casa del Congreso de Angostura', 'Catedral', 'Angostura del Orinoco', 'Bolivar', 'Arquitectura Colonial');
INSERT INTO Pertenece 
    VALUES ('Salto Kama Meru', 'Santa Elena de Uairen', 'Gran Sabana', 'Bolivar', 'Patrimonio Natural');
INSERT INTO Pertenece 
    VALUES ('Centro Historico de Coro', 'Santa Ana', 'Miranda', 'Falcon', 'Arquitectura Colonial');
INSERT INTO Pertenece 
    VALUES ('Centro Historico de Coro', 'Santa Ana', 'Miranda', 'Falcon', 'Monumento Historico');
INSERT INTO Pertenece 
    VALUES ('Muelle Turistico de Bobures', 'San Jose', 'Sucre', 'Zulia', 'Plaza y Espacio Urbano');
INSERT INTO Pertenece 
    VALUES ('Plaza Venezuela', 'El Recreo', 'Libertador', 'Distrito Capital', 'Plaza y Espacio Urbano');
INSERT INTO Pertenece 
    VALUES ('Cuartel de la Montana', 'San Pedro', 'Libertador', 'Distrito Capital', 'Monumento Historico');
INSERT INTO Pertenece 
    VALUES ('Cuartel de la Montana', 'San Pedro', 'Libertador', 'Distrito Capital', 'Museo y Arte');
INSERT INTO Pertenece 
    VALUES ('Palacio de las Academias', 'Catedral', 'Libertador', 'Distrito Capital', 'Arquitectura Colonial');
INSERT INTO Pertenece 
    VALUES ('Palacio de las Academias', 'Catedral', 'Libertador', 'Distrito Capital', 'Monumento Historico');
INSERT INTO Pertenece 
    VALUES ('Museo de Arte Contemporaneo', 'San Agustin', 'Libertador', 'Distrito Capital', 'Museo y Arte');
INSERT INTO Pertenece 
    VALUES ('Jardin Botanico de Caracas', 'San Pedro', 'Libertador', 'Distrito Capital', 'Patrimonio Natural');
INSERT INTO Pertenece 
    VALUES ('El Calvario Parque Ezequiel Zamora', 'La Pastora', 'Libertador', 'Distrito Capital', 'Plaza y Espacio Urbano');
INSERT INTO Pertenece 
    VALUES ('El Calvario Parque Ezequiel Zamora', 'La Pastora', 'Libertador', 'Distrito Capital', 'Mirador Panoramico');
INSERT INTO Pertenece 
    VALUES ('Bas?lica de Santa Teresa', 'Santa Teresa', 'Libertador', 'Distrito Capital', 'Religioso');
INSERT INTO Pertenece 
    VALUES ('Bas?lica de Santa Teresa', 'Santa Teresa', 'Libertador', 'Distrito Capital', 'Arquitectura Colonial');
INSERT INTO Pertenece 
    VALUES ('Hacienda La Trinidad Parque Cultural', 'Nuestra Senora del Rosario de Baruta', 'Baruta', 'Miranda', 'Museo y Arte');
INSERT INTO Pertenece 
    VALUES ('Hacienda La Trinidad Parque Cultural', 'Nuestra Senora del Rosario de Baruta', 'Baruta', 'Miranda', 'Patrimonio Natural');
INSERT INTO Pertenece 
    VALUES ('Pueblo de Los Teques', 'Los Teques', 'Guaicaipuro', 'Miranda', 'Plaza y Espacio Urbano');
INSERT INTO Pertenece 
    VALUES ('Pueblo de Los Teques', 'Los Teques', 'Guaicaipuro', 'Miranda', 'Arquitectura Colonial');
INSERT INTO Pertenece 
    VALUES ('Plaza Bolivar de Chacao', 'Chacao', 'Chacao', 'Miranda', 'Plaza y Espacio Urbano');
INSERT INTO Pertenece 
    VALUES ('Plaza Bolivar de Chacao', 'Chacao', 'Chacao', 'Miranda', 'Monumento Historico');
INSERT INTO Pertenece 
    VALUES ('Centro de Arte Los Galpones', 'Leoncio Martinez', 'Sucre', 'Miranda', 'Museo y Arte');
INSERT INTO Pertenece 
    VALUES ('Teleferico de Merida Mukumbari', 'Domingo Pena', 'Libertador', 'Merida', 'Mirador Panoramico');
INSERT INTO Pertenece 
    VALUES ('Teleferico de Merida Mukumbari', 'Domingo Pena', 'Libertador', 'Merida', 'Patrimonio Natural');
INSERT INTO Pertenece 
    VALUES ('Plaza Bolivar de Merida', 'El Sagrario', 'Libertador', 'Merida', 'Plaza y Espacio Urbano');
INSERT INTO Pertenece 
    VALUES ('Plaza Bolivar de Merida', 'El Sagrario', 'Libertador', 'Merida', 'Monumento Historico');
INSERT INTO Pertenece 
    VALUES ('Mercado Principal de Merida', 'Milla', 'Libertador', 'Merida', 'Gastronomia y Mercado');
INSERT INTO Pertenece 
    VALUES ('Mercado Principal de Merida', 'Milla', 'Libertador', 'Merida', 'Arquitectura Colonial');
INSERT INTO Pertenece 
    VALUES ('Parque Nacional Sierra Nevada', 'Mucuruba', 'Santos Marquina', 'Merida', 'Patrimonio Natural');
INSERT INTO Pertenece 
    VALUES ('Pueblo de Los Nevados', 'Los Nevados', 'Libertador', 'Merida', 'Arquitectura Colonial');
INSERT INTO Pertenece 
    VALUES ('Pueblo de Los Nevados', 'Los Nevados', 'Libertador', 'Merida', 'Patrimonio Natural');
INSERT INTO Pertenece 
    VALUES ('Jardin Botanico de Merida', 'Caracciolo Parra Perez', 'Libertador', 'Merida', 'Patrimonio Natural');
INSERT INTO Pertenece 
    VALUES ('Catedral de Barquisimeto', 'Catedral', 'Iribarren', 'Lara', 'Religioso');
INSERT INTO Pertenece 
    VALUES ('Catedral de Barquisimeto', 'Catedral', 'Iribarren', 'Lara', 'Arquitectura Colonial');
INSERT INTO Pertenece 
    VALUES ('Monumento al Sol Naciente', 'Concepcion', 'Iribarren', 'Lara', 'Monumento Historico');
INSERT INTO Pertenece 
    VALUES ('Monumento al Sol Naciente', 'Concepcion', 'Iribarren', 'Lara', 'Plaza y Espacio Urbano');
INSERT INTO Pertenece 
    VALUES ('Museo de Barquisimeto', 'Santa Rosa', 'Iribarren', 'Lara', 'Museo y Arte');
INSERT INTO Pertenece 
    VALUES ('Flor de Venezuela', 'Concepcion', 'Iribarren', 'Lara', 'Monumento Historico');
INSERT INTO Pertenece 
    VALUES ('Flor de Venezuela', 'Concepcion', 'Iribarren', 'Lara', 'Mirador Panoramico');
INSERT INTO Pertenece 
    VALUES ('Parque Zoologico y Botanico Bararida', 'Concepcion', 'Iribarren', 'Lara', 'Patrimonio Natural');
INSERT INTO Pertenece 
    VALUES ('Iglesia de Santa Rosa', 'Santa Rosa', 'Iribarren', 'Lara', 'Religioso');
INSERT INTO Pertenece 
    VALUES ('Plaza Bolivar de Cabudare', 'Cabudare', 'Palavecino', 'Lara', 'Plaza y Espacio Urbano');
INSERT INTO Pertenece 
    VALUES ('Monumento a la Batalla de Quibor', 'Juan Bautista Rodriguez', 'Jimenez', 'Lara', 'Monumento Historico');
INSERT INTO Pertenece 
    VALUES ('Campo de Carabobo', 'San Blas', 'Valencia', 'Carabobo', 'Monumento Historico');
INSERT INTO Pertenece 
    VALUES ('Campo de Carabobo', 'San Blas', 'Valencia', 'Carabobo', 'Patrimonio Natural');
INSERT INTO Pertenece 
    VALUES ('Plaza Bolivar de Valencia', 'Catedral', 'Valencia', 'Carabobo', 'Plaza y Espacio Urbano');
INSERT INTO Pertenece 
    VALUES ('Plaza Bolivar de Valencia', 'Catedral', 'Valencia', 'Carabobo', 'Monumento Historico');
INSERT INTO Pertenece 
    VALUES ('Casa de la Cultura de Valencia', 'San Jose', 'Valencia', 'Carabobo', 'Museo y Arte');
INSERT INTO Pertenece 
    VALUES ('Teatro Municipal de Valencia', 'Catedral', 'Valencia', 'Carabobo', 'Monumento Historico');
INSERT INTO Pertenece 
    VALUES ('Teatro Municipal de Valencia', 'Catedral', 'Valencia', 'Carabobo', 'Museo y Arte');
INSERT INTO Pertenece 
    VALUES ('Fortin Solano', 'Urbana San Jose', 'Puerto Cabello', 'Carabobo', 'Fortificacion Militar');
INSERT INTO Pertenece 
    VALUES ('Fortin Solano', 'Urbana San Jose', 'Puerto Cabello', 'Carabobo', 'Monumento Historico');
INSERT INTO Pertenece 
    VALUES ('Calle de los Lanceros', 'Urbana San Jose', 'Puerto Cabello', 'Carabobo', 'Arquitectura Colonial');
INSERT INTO Pertenece 
    VALUES ('Parque Negra Hipolita', 'Naguanagua', 'Naguanagua', 'Carabobo', 'Patrimonio Natural');
INSERT INTO Pertenece 
    VALUES ('Parque Negra Hipolita', 'Naguanagua', 'Naguanagua', 'Carabobo', 'Plaza y Espacio Urbano');
INSERT INTO Pertenece 
    VALUES ('Mausoleo del Libertador en Maracay', 'Pedro Maria Freites', 'Girardot', 'Aragua', 'Monumento Historico');
INSERT INTO Pertenece 
    VALUES ('Plaza Bolivar de Maracay', 'Pedro Maria Freites', 'Girardot', 'Aragua', 'Plaza y Espacio Urbano');
INSERT INTO Pertenece 
    VALUES ('Museo Aeronautico de Maracay', 'Los Tacarigua', 'Girardot', 'Aragua', 'Museo y Arte');
INSERT INTO Pertenece 
    VALUES ('Colonia Tovar Centro Historico', 'El Limon', 'Mario Briceno Iragorry', 'Aragua', 'Arquitectura Colonial');
INSERT INTO Pertenece 
    VALUES ('Colonia Tovar Centro Historico', 'El Limon', 'Mario Briceno Iragorry', 'Aragua', 'Gastronomia y Mercado');
INSERT INTO Pertenece 
    VALUES ('Casa Fuerte de Barcelona', 'El Carmen', 'Simon Bolivar', 'Anzoategui', 'Fortificacion Militar');
INSERT INTO Pertenece 
    VALUES ('Casa Fuerte de Barcelona', 'El Carmen', 'Simon Bolivar', 'Anzoategui', 'Monumento Historico');
INSERT INTO Pertenece 
    VALUES ('Puente Angostura Historico', 'El Carmen', 'Simon Bolivar', 'Anzoategui', 'Monumento Historico');
INSERT INTO Pertenece 
    VALUES ('Playa Mansa de Lecheria', 'Lecheria', 'Diego Bautista Urbaneja', 'Anzoategui', 'Patrimonio Natural');
INSERT INTO Pertenece 
    VALUES ('Plaza Bolivar de San Cristobal', 'La Concordia', 'San Cristobal', 'Tachira', 'Plaza y Espacio Urbano');
INSERT INTO Pertenece 
    VALUES ('Catedral de San Cristobal', 'La Concordia', 'San Cristobal', 'Tachira', 'Religioso');
INSERT INTO Pertenece 
    VALUES ('Catedral de San Cristobal', 'La Concordia', 'San Cristobal', 'Tachira', 'Arquitectura Colonial');
INSERT INTO Pertenece 
    VALUES ('Puente Libertador', 'San Juan Bautista', 'San Cristobal', 'Tachira', 'Monumento Historico');
INSERT INTO Pertenece 
    VALUES ('Basilica de Nuestra Senora de la Consolacion', 'T?riba', 'Cardenas', 'Tachira', 'Religioso');
INSERT INTO Pertenece 
    VALUES ('Cerro Santa Ana Paraguan?', 'Santa Ana', 'Miranda', 'Falcon', 'Patrimonio Natural');
INSERT INTO Pertenece 
    VALUES ('Cerro Santa Ana Paraguan?', 'Santa Ana', 'Miranda', 'Falcon', 'Mirador Panoramico');
INSERT INTO Pertenece 
    VALUES ('Playa El Agua', 'Agua Verde', 'Maneiro', 'Nueva Esparta', 'Patrimonio Natural');
INSERT INTO Pertenece 
    VALUES ('Laguna de Canaima', 'Canaima', 'Gran Sabana', 'Bolivar', 'Patrimonio Natural');
INSERT INTO Pertenece 
    VALUES ('Laguna de Canaima', 'Canaima', 'Gran Sabana', 'Bolivar', 'Mirador Panoramico');
INSERT INTO Pertenece 
    VALUES ('Salto Angel Mirador', 'Canaima', 'Gran Sabana', 'Bolivar', 'Patrimonio Natural');
INSERT INTO Pertenece 
    VALUES ('Monumento Natural M?danos de Coro', 'Judibana', 'Los Taques', 'Falcon', 'Patrimonio Natural');
-- 7. HORARIOS (Para hitos con libreAcceso = 'N')
INSERT INTO Horario 
    VALUES ('Martes', '09:00', '16:30', 'Panteon Nacional', 'Altagracia', 'Libertador', 'Distrito Capital');
INSERT INTO Horario 
    VALUES ('Miercoles', '09:00', '16:30', 'Panteon Nacional', 'Altagracia', 'Libertador', 'Distrito Capital');
INSERT INTO Horario 
    VALUES ('Jueves', '09:00', '16:30', 'Panteon Nacional', 'Altagracia', 'Libertador', 'Distrito Capital');
INSERT INTO Horario 
    VALUES ('Viernes', '09:00', '16:30', 'Panteon Nacional', 'Altagracia', 'Libertador', 'Distrito Capital');
INSERT INTO Horario 
    VALUES ('Sabado', '10:00', '16:00', 'Panteon Nacional', 'Altagracia', 'Libertador', 'Distrito Capital');
INSERT INTO Horario 
    VALUES ('Domingo', '10:00', '16:00', 'Panteon Nacional', 'Altagracia', 'Libertador', 'Distrito Capital');
INSERT INTO Horario 
    VALUES ('Martes', '09:00', '16:00', 'Casa Natal del Libertador', 'Catedral', 'Libertador', 'Distrito Capital');
INSERT INTO Horario 
    VALUES ('Miercoles', '09:00', '16:00', 'Casa Natal del Libertador', 'Catedral', 'Libertador', 'Distrito Capital');
INSERT INTO Horario 
    VALUES ('Jueves', '09:00', '16:00', 'Casa Natal del Libertador', 'Catedral', 'Libertador', 'Distrito Capital');
INSERT INTO Horario 
    VALUES ('Viernes', '09:00', '16:00', 'Casa Natal del Libertador', 'Catedral', 'Libertador', 'Distrito Capital');
INSERT INTO Horario 
    VALUES ('Sabado', '09:30', '15:30', 'Casa Natal del Libertador', 'Catedral', 'Libertador', 'Distrito Capital');
INSERT INTO Horario 
    VALUES ('Martes', '09:00', '17:00', 'Museo de Bellas Artes', 'San Agustin', 'Libertador', 'Distrito Capital');
INSERT INTO Horario 
    VALUES ('Miercoles', '09:00', '17:00', 'Museo de Bellas Artes', 'San Agustin', 'Libertador', 'Distrito Capital');
INSERT INTO Horario 
    VALUES ('Jueves', '09:00', '17:00', 'Museo de Bellas Artes', 'San Agustin', 'Libertador', 'Distrito Capital');
INSERT INTO Horario 
    VALUES ('Viernes', '09:00', '17:00', 'Museo de Bellas Artes', 'San Agustin', 'Libertador', 'Distrito Capital');
INSERT INTO Horario 
    VALUES ('Sabado', '10:00', '17:00', 'Museo de Bellas Artes', 'San Agustin', 'Libertador', 'Distrito Capital');
INSERT INTO Horario 
    VALUES ('Domingo', '10:00', '17:00', 'Museo de Bellas Artes', 'San Agustin', 'Libertador', 'Distrito Capital');
INSERT INTO Horario 
    VALUES ('Miercoles', '10:00', '18:00', 'Galeria de Arte Nivel Planta Baja', 'San Jose', 'Libertador', 'Distrito Capital');
INSERT INTO Horario 
    VALUES ('Jueves', '10:00', '18:00', 'Galeria de Arte Nivel Planta Baja', 'San Jose', 'Libertador', 'Distrito Capital');
INSERT INTO Horario 
    VALUES ('Viernes', '10:00', '18:00', 'Galeria de Arte Nivel Planta Baja', 'San Jose', 'Libertador', 'Distrito Capital');
INSERT INTO Horario 
    VALUES ('Sabado', '10:00', '19:00', 'Galeria de Arte Nivel Planta Baja', 'San Jose', 'Libertador', 'Distrito Capital');
INSERT INTO Horario 
    VALUES ('Jueves', '14:00', '21:00', 'Mirador Urbano Nivel Terraza', 'San Jose', 'Libertador', 'Distrito Capital');
INSERT INTO Horario 
    VALUES ('Viernes', '14:00', '22:00', 'Mirador Urbano Nivel Terraza', 'San Jose', 'Libertador', 'Distrito Capital');
INSERT INTO Horario 
    VALUES ('Sabado', '12:00', '22:00', 'Mirador Urbano Nivel Terraza', 'San Jose', 'Libertador', 'Distrito Capital');
INSERT INTO Horario 
    VALUES ('Martes', '06:00', '17:30', 'Parque Generalisimo Francisco de Miranda', 'Chacao', 'Chacao', 'Miranda');
INSERT INTO Horario 
    VALUES ('Miercoles', '06:00', '17:30', 'Parque Generalisimo Francisco de Miranda', 'Chacao', 'Chacao', 'Miranda');
INSERT INTO Horario 
    VALUES ('Jueves', '06:00', '17:30', 'Parque Generalisimo Francisco de Miranda', 'Chacao', 'Chacao', 'Miranda');
INSERT INTO Horario 
    VALUES ('Viernes', '06:00', '17:30', 'Parque Generalisimo Francisco de Miranda', 'Chacao', 'Chacao', 'Miranda');
INSERT INTO Horario 
    VALUES ('Sabado', '06:00', '17:30', 'Parque Generalisimo Francisco de Miranda', 'Chacao', 'Chacao', 'Miranda');
INSERT INTO Horario 
    VALUES ('Domingo', '06:00', '17:30', 'Parque Generalisimo Francisco de Miranda', 'Chacao', 'Chacao', 'Miranda');
INSERT INTO Horario 
    VALUES ('Lunes', '08:00', '18:00', 'Castillo San Carlos de Borromeo', 'Pampatar', 'Maneiro', 'Nueva Esparta');
INSERT INTO Horario 
    VALUES ('Martes', '08:00', '18:00', 'Castillo San Carlos de Borromeo', 'Pampatar', 'Maneiro', 'Nueva Esparta');
INSERT INTO Horario 
    VALUES ('Miercoles', '08:00', '18:00', 'Castillo San Carlos de Borromeo', 'Pampatar', 'Maneiro', 'Nueva Esparta');
INSERT INTO Horario 
    VALUES ('Jueves', '08:00', '18:00', 'Castillo San Carlos de Borromeo', 'Pampatar', 'Maneiro', 'Nueva Esparta');
INSERT INTO Horario 
    VALUES ('Viernes', '08:00', '18:00', 'Castillo San Carlos de Borromeo', 'Pampatar', 'Maneiro', 'Nueva Esparta');
INSERT INTO Horario 
    VALUES ('Sabado', '08:30', '18:30', 'Castillo San Carlos de Borromeo', 'Pampatar', 'Maneiro', 'Nueva Esparta');
INSERT INTO Horario 
    VALUES ('Domingo', '08:30', '18:30', 'Castillo San Carlos de Borromeo', 'Pampatar', 'Maneiro', 'Nueva Esparta');
INSERT INTO Horario 
    VALUES ('Martes', '10:00', '16:00', 'Cuartel de la Montana', 'San Pedro', 'Libertador', 'Distrito Capital');
INSERT INTO Horario 
    VALUES ('Miercoles', '10:00', '16:00', 'Cuartel de la Montana', 'San Pedro', 'Libertador', 'Distrito Capital');
INSERT INTO Horario 
    VALUES ('Jueves', '10:00', '16:00', 'Cuartel de la Montana', 'San Pedro', 'Libertador', 'Distrito Capital');
INSERT INTO Horario 
    VALUES ('Viernes', '10:00', '16:00', 'Cuartel de la Montana', 'San Pedro', 'Libertador', 'Distrito Capital');
INSERT INTO Horario 
    VALUES ('Sabado', '10:00', '14:00', 'Cuartel de la Montana', 'San Pedro', 'Libertador', 'Distrito Capital');
INSERT INTO Horario 
    VALUES ('Lunes', '09:00', '15:00', 'Palacio de las Academias', 'Catedral', 'Libertador', 'Distrito Capital');
INSERT INTO Horario 
    VALUES ('Martes', '09:00', '15:00', 'Palacio de las Academias', 'Catedral', 'Libertador', 'Distrito Capital');
INSERT INTO Horario 
    VALUES ('Miercoles', '09:00', '15:00', 'Palacio de las Academias', 'Catedral', 'Libertador', 'Distrito Capital');
INSERT INTO Horario 
    VALUES ('Martes', '10:00', '17:00', 'Museo de Arte Contemporaneo', 'San Agustin', 'Libertador', 'Distrito Capital');
INSERT INTO Horario 
    VALUES ('Miercoles', '10:00', '17:00', 'Museo de Arte Contemporaneo', 'San Agustin', 'Libertador', 'Distrito Capital');
INSERT INTO Horario 
    VALUES ('Jueves', '10:00', '17:00', 'Museo de Arte Contemporaneo', 'San Agustin', 'Libertador', 'Distrito Capital');
INSERT INTO Horario 
    VALUES ('Martes', '08:00', '16:00', 'Jardin Botanico de Caracas', 'San Pedro', 'Libertador', 'Distrito Capital');
INSERT INTO Horario 
    VALUES ('Jueves', '08:00', '16:00', 'Jardin Botanico de Caracas', 'San Pedro', 'Libertador', 'Distrito Capital');
INSERT INTO Horario 
    VALUES ('Sabado', '09:00', '15:00', 'Jardin Botanico de Caracas', 'San Pedro', 'Libertador', 'Distrito Capital');
INSERT INTO Horario 
    VALUES ('Lunes', '07:00', '18:00', 'Bas?lica de Santa Teresa', 'Santa Teresa', 'Libertador', 'Distrito Capital');
INSERT INTO Horario 
    VALUES ('Miercoles', '07:00', '18:00', 'Bas?lica de Santa Teresa', 'Santa Teresa', 'Libertador', 'Distrito Capital');
INSERT INTO Horario 
    VALUES ('Domingo', '07:00', '13:00', 'Bas?lica de Santa Teresa', 'Santa Teresa', 'Libertador', 'Distrito Capital');
INSERT INTO Horario 
    VALUES ('Martes', '09:00', '17:00', 'Hacienda La Trinidad Parque Cultural', 'Nuestra Senora del Rosario de Baruta', 'Baruta', 'Miranda');
INSERT INTO Horario 
    VALUES ('Sabado', '09:00', '17:00', 'Hacienda La Trinidad Parque Cultural', 'Nuestra Senora del Rosario de Baruta', 'Baruta', 'Miranda');
INSERT INTO Horario 
    VALUES ('Domingo', '09:00', '17:00', 'Hacienda La Trinidad Parque Cultural', 'Nuestra Senora del Rosario de Baruta', 'Baruta', 'Miranda');
INSERT INTO Horario 
    VALUES ('Martes', '10:00', '18:00', 'Centro de Arte Los Galpones', 'Leoncio Martinez', 'Sucre', 'Miranda');
INSERT INTO Horario 
    VALUES ('Viernes', '10:00', '18:00', 'Centro de Arte Los Galpones', 'Leoncio Martinez', 'Sucre', 'Miranda');
INSERT INTO Horario 
    VALUES ('Sabado', '10:00', '18:00', 'Centro de Arte Los Galpones', 'Leoncio Martinez', 'Sucre', 'Miranda');
INSERT INTO Horario 
    VALUES ('Martes', '08:00', '16:00', 'Teleferico de Merida Mukumbari', 'Domingo Pena', 'Libertador', 'Merida');
INSERT INTO Horario 
    VALUES ('Jueves', '08:00', '16:00', 'Teleferico de Merida Mukumbari', 'Domingo Pena', 'Libertador', 'Merida');
INSERT INTO Horario 
    VALUES ('Sabado', '08:00', '16:00', 'Teleferico de Merida Mukumbari', 'Domingo Pena', 'Libertador', 'Merida');
INSERT INTO Horario 
    VALUES ('Lunes', '07:00', '17:00', 'Mercado Principal de Merida', 'Milla', 'Libertador', 'Merida');
INSERT INTO Horario 
    VALUES ('Miercoles', '07:00', '17:00', 'Mercado Principal de Merida', 'Milla', 'Libertador', 'Merida');
INSERT INTO Horario 
    VALUES ('Sabado', '07:00', '15:00', 'Mercado Principal de Merida', 'Milla', 'Libertador', 'Merida');
INSERT INTO Horario 
    VALUES ('Martes', '08:00', '15:00', 'Jardin Botanico de Merida', 'Caracciolo Parra Perez', 'Libertador', 'Merida');
INSERT INTO Horario 
    VALUES ('Jueves', '08:00', '15:00', 'Jardin Botanico de Merida', 'Caracciolo Parra Perez', 'Libertador', 'Merida');
INSERT INTO Horario 
    VALUES ('Lunes', '08:00', '17:00', 'Catedral de Barquisimeto', 'Catedral', 'Iribarren', 'Lara');
INSERT INTO Horario 
    VALUES ('Miercoles', '08:00', '17:00', 'Catedral de Barquisimeto', 'Catedral', 'Iribarren', 'Lara');
INSERT INTO Horario 
    VALUES ('Domingo', '07:00', '12:00', 'Catedral de Barquisimeto', 'Catedral', 'Iribarren', 'Lara');
INSERT INTO Horario 
    VALUES ('Martes', '09:00', '16:00', 'Museo de Barquisimeto', 'Santa Rosa', 'Iribarren', 'Lara');
INSERT INTO Horario 
    VALUES ('Jueves', '09:00', '16:00', 'Museo de Barquisimeto', 'Santa Rosa', 'Iribarren', 'Lara');
INSERT INTO Horario 
    VALUES ('Martes', '09:00', '17:00', 'Flor de Venezuela', 'Concepcion', 'Iribarren', 'Lara');
INSERT INTO Horario 
    VALUES ('Sabado', '10:00', '18:00', 'Flor de Venezuela', 'Concepcion', 'Iribarren', 'Lara');
INSERT INTO Horario 
    VALUES ('Martes', '09:00', '16:00', 'Parque Zoologico y Botanico Bararida', 'Concepcion', 'Iribarren', 'Lara');
INSERT INTO Horario 
    VALUES ('Sabado', '09:00', '16:30', 'Parque Zoologico y Botanico Bararida', 'Concepcion', 'Iribarren', 'Lara');
INSERT INTO Horario 
    VALUES ('Domingo', '09:00', '16:30', 'Parque Zoologico y Botanico Bararida', 'Concepcion', 'Iribarren', 'Lara');
INSERT INTO Horario 
    VALUES ('Martes', '09:00', '16:00', 'Campo de Carabobo', 'San Blas', 'Valencia', 'Carabobo');
INSERT INTO Horario 
    VALUES ('Jueves', '09:00', '16:00', 'Campo de Carabobo', 'San Blas', 'Valencia', 'Carabobo');
INSERT INTO Horario 
    VALUES ('Domingo', '09:00', '15:00', 'Campo de Carabobo', 'San Blas', 'Valencia', 'Carabobo');
INSERT INTO Horario 
    VALUES ('Lunes', '08:30', '16:30', 'Casa de la Cultura de Valencia', 'San Jose', 'Valencia', 'Carabobo');
INSERT INTO Horario 
    VALUES ('Miercoles', '08:30', '16:30', 'Casa de la Cultura de Valencia', 'San Jose', 'Valencia', 'Carabobo');
INSERT INTO Horario 
    VALUES ('Martes', '10:00', '17:00', 'Teatro Municipal de Valencia', 'Catedral', 'Valencia', 'Carabobo');
INSERT INTO Horario 
    VALUES ('Viernes', '10:00', '17:00', 'Teatro Municipal de Valencia', 'Catedral', 'Valencia', 'Carabobo');
INSERT INTO Horario 
    VALUES ('Martes', '09:00', '16:30', 'Fortin Solano', 'Urbana San Jose', 'Puerto Cabello', 'Carabobo');
INSERT INTO Horario 
    VALUES ('Sabado', '09:00', '17:00', 'Fortin Solano', 'Urbana San Jose', 'Puerto Cabello', 'Carabobo');
INSERT INTO Horario 
    VALUES ('Domingo', '09:00', '17:00', 'Fortin Solano', 'Urbana San Jose', 'Puerto Cabello', 'Carabobo');
INSERT INTO Horario 
    VALUES ('Martes', '09:00', '16:00', 'Mausoleo del Libertador en Maracay', 'Pedro Maria Freites', 'Girardot', 'Aragua');
INSERT INTO Horario 
    VALUES ('Jueves', '09:00', '16:00', 'Mausoleo del Libertador en Maracay', 'Pedro Maria Freites', 'Girardot', 'Aragua');
INSERT INTO Horario 
    VALUES ('Martes', '09:00', '16:00', 'Museo Aeronautico de Maracay', 'Los Tacarigua', 'Girardot', 'Aragua');
INSERT INTO Horario 
    VALUES ('Sabado', '09:00', '15:00', 'Museo Aeronautico de Maracay', 'Los Tacarigua', 'Girardot', 'Aragua');
INSERT INTO Horario 
    VALUES ('Martes', '09:00', '16:00', 'Casa Fuerte de Barcelona', 'El Carmen', 'Simon Bolivar', 'Anzoategui');
INSERT INTO Horario 
    VALUES ('Jueves', '09:00', '16:00', 'Casa Fuerte de Barcelona', 'El Carmen', 'Simon Bolivar', 'Anzoategui');
INSERT INTO Horario 
    VALUES ('Sabado', '09:00', '14:00', 'Casa Fuerte de Barcelona', 'El Carmen', 'Simon Bolivar', 'Anzoategui');
INSERT INTO Horario 
    VALUES ('Lunes', '07:00', '18:00', 'Catedral de San Cristobal', 'La Concordia', 'San Cristobal', 'Tachira');
INSERT INTO Horario 
    VALUES ('Miercoles', '07:00', '18:00', 'Catedral de San Cristobal', 'La Concordia', 'San Cristobal', 'Tachira');
INSERT INTO Horario 
    VALUES ('Domingo', '07:00', '13:00', 'Catedral de San Cristobal', 'La Concordia', 'San Cristobal', 'Tachira');
INSERT INTO Horario 
    VALUES ('Lunes', '06:30', '18:00', 'Basilica de Nuestra Senora de la Consolacion', 'T?riba', 'Cardenas', 'Tachira');
INSERT INTO Horario 
    VALUES ('Sabado', '06:30', '18:00', 'Basilica de Nuestra Senora de la Consolacion', 'T?riba', 'Cardenas', 'Tachira');
INSERT INTO Horario 
    VALUES ('Domingo', '06:30', '14:00', 'Basilica de Nuestra Senora de la Consolacion', 'T?riba', 'Cardenas', 'Tachira');
-- 8. PUNTOS DE ANCLAJE DE REALIDAD AUMENTADA
INSERT INTO PuntoAnclaje (escalaVisualizacion, rotacion, azimut, latitud, longitud, altitud, inclinacion, radio, codRecurso3D, nombreH, nombreP, nombreM, nombreE)
    VALUES (1.25, 0.00, 180.00, 10.506064, -66.914639, 1.50, 5.00, 35.00, 'RA_ESTATUA_BOLIVAR_3D', 'Plaza Bolivar de Caracas', 'Catedral', 'Libertador', 'Distrito Capital');
INSERT INTO PuntoAnclaje (escalaVisualizacion, rotacion, azimut, latitud, longitud, altitud, inclinacion, radio, codRecurso3D, nombreH, nombreP, nombreM, nombreE)
    VALUES (1.50, 15.00, 90.00, 10.511944, -66.912222, 3.00, 10.00, 40.00, 'RA_FACHADA_PANTEON_1875', 'Panteon Nacional', 'Altagracia', 'Libertador', 'Distrito Capital');
INSERT INTO PuntoAnclaje (escalaVisualizacion, rotacion, azimut, latitud, longitud, altitud, inclinacion, radio, codRecurso3D, nombreH, nombreP, nombreM, nombreE)
    VALUES (1.00, 0.00, 270.00, 10.504722, -66.913056, 1.20, 0.00, 25.00, 'RA_PATIO_COLONIAL_1783', 'Casa Natal del Libertador', 'Catedral', 'Libertador', 'Distrito Capital');
INSERT INTO PuntoAnclaje (escalaVisualizacion, rotacion, azimut, latitud, longitud, altitud, inclinacion, radio, codRecurso3D, nombreH, nombreP, nombreM, nombreE)
    VALUES (1.80, 0.00, 150.00, 10.508200, -66.905100, 155.00, -10.00, 45.00, 'RA_PANORAMICA_VALLE_CARACAS_3D', 'Mirador Urbano Nivel Terraza', 'San Jose', 'Libertador', 'Distrito Capital');
INSERT INTO PuntoAnclaje (escalaVisualizacion, rotacion, azimut, latitud, longitud, altitud, inclinacion, radio, codRecurso3D, nombreH, nombreP, nombreM, nombreE)
    VALUES (2.00, 45.00, 120.00, 10.496389, -66.843056, 2.00, 0.00, 50.00, 'RA_NAO_SANTA_MARIA_3D', 'Parque Generalisimo Francisco de Miranda', 'Chacao', 'Chacao', 'Miranda');
INSERT INTO PuntoAnclaje (escalaVisualizacion, rotacion, azimut, latitud, longitud, altitud, inclinacion, radio, codRecurso3D, nombreH, nombreP, nombreM, nombreE)
    VALUES (1.75, 10.00, 45.00, 10.996944, -63.796389, 4.50, -5.00, 60.00, 'RA_CANONES_PAMPATAR_3D', 'Castillo San Carlos de Borromeo', 'Pampatar', 'Maneiro', 'Nueva Esparta');
INSERT INTO PuntoAnclaje (escalaVisualizacion, rotacion, azimut, latitud, longitud, altitud, inclinacion, radio, codRecurso3D, nombreH, nombreP, nombreM, nombreE)
    VALUES (1.40, 0.00, 315.00, 8.144722, -63.549167, 1.80, 0.00, 30.00, 'RA_DISCURSO_ANGOSTURA_3D', 'Casa del Congreso de Angostura', 'Catedral', 'Angostura del Orinoco', 'Bolivar');
INSERT INTO PuntoAnclaje (escalaVisualizacion, rotacion, azimut, latitud, longitud, altitud, inclinacion, radio, codRecurso3D, nombreH, nombreP, nombreM, nombreE)
    VALUES (1.60, 20.00, 200.00, 11.404444, -69.673333, 2.20, 3.00, 45.00, 'RA_CASCO_COLONIAL_CORO_3D', 'Centro Historico de Coro', 'Santa Ana', 'Miranda', 'Falcon');
INSERT INTO PuntoAnclaje (escalaVisualizacion, rotacion, azimut, latitud, longitud, altitud, inclinacion, radio, codRecurso3D, nombreH, nombreP, nombreM, nombreE)
    VALUES (1.30, 0.00, 45.00, 10.500833, -66.896944, 2.00, 0.00, 35.00, 'RA_ESCULTURA_BELLAS_ARTES_3D', 'Museo de Bellas Artes', 'San Agustin', 'Libertador', 'Distrito Capital');
INSERT INTO PuntoAnclaje (escalaVisualizacion, rotacion, azimut, latitud, longitud, altitud, inclinacion, radio, codRecurso3D, nombreH, nombreP, nombreM, nombreE)
    VALUES (1.20, 0.00, 90.00, 10.506389, -66.925556, 1.80, 0.00, 40.00, 'RA_MAUSOLEO_CUARTEL_3D', 'Cuartel de la Montana', 'San Pedro', 'Libertador', 'Distrito Capital');
INSERT INTO PuntoAnclaje (escalaVisualizacion, rotacion, azimut, latitud, longitud, altitud, inclinacion, radio, codRecurso3D, nombreH, nombreP, nombreM, nombreE)
    VALUES (1.50, 10.00, 135.00, 8.597500, -71.143611, 2.50, 5.00, 30.00, 'RA_FACHADA_CATEDRAL_MERIDA_3D', 'Catedral Basilica Menor de Merida', 'El Sagrario', 'Libertador', 'Merida');
INSERT INTO PuntoAnclaje (escalaVisualizacion, rotacion, azimut, latitud, longitud, altitud, inclinacion, radio, codRecurso3D, nombreH, nombreP, nombreM, nombreE)
    VALUES (2.20, 0.00, 60.00, 8.592500, -71.150833, 3.00, -5.00, 50.00, 'RA_CABINA_TELEFERICO_3D', 'Teleferico de Merida Mukumbari', 'Domingo Pena', 'Libertador', 'Merida');
INSERT INTO PuntoAnclaje (escalaVisualizacion, rotacion, azimut, latitud, longitud, altitud, inclinacion, radio, codRecurso3D, nombreH, nombreP, nombreM, nombreE)
    VALUES (1.10, 0.00, 180.00, 10.073889, -69.322778, 1.50, 0.00, 25.00, 'RA_VITRAL_CATEDRAL_BARQUISIMETO_3D', 'Catedral de Barquisimeto', 'Catedral', 'Iribarren', 'Lara');
INSERT INTO PuntoAnclaje (escalaVisualizacion, rotacion, azimut, latitud, longitud, altitud, inclinacion, radio, codRecurso3D, nombreH, nombreP, nombreM, nombreE)
    VALUES (1.80, 15.00, 210.00, 10.067778, -69.318889, 2.00, 0.00, 45.00, 'RA_SOL_NACIENTE_3D', 'Monumento al Sol Naciente', 'Concepcion', 'Iribarren', 'Lara');
INSERT INTO PuntoAnclaje (escalaVisualizacion, rotacion, azimut, latitud, longitud, altitud, inclinacion, radio, codRecurso3D, nombreH, nombreP, nombreM, nombreE)
    VALUES (1.60, 0.00, 300.00, 10.006389, -68.173889, 2.20, 0.00, 60.00, 'RA_ARCO_CARABOBO_3D', 'Campo de Carabobo', 'San Blas', 'Valencia', 'Carabobo');
INSERT INTO PuntoAnclaje (escalaVisualizacion, rotacion, azimut, latitud, longitud, altitud, inclinacion, radio, codRecurso3D, nombreH, nombreP, nombreM, nombreE)
    VALUES (1.40, 5.00, 120.00, 10.463889, -68.012778, 3.50, -8.00, 55.00, 'RA_CANON_FORTIN_SOLANO_3D', 'Fortin Solano', 'Urbana San Jose', 'Puerto Cabello', 'Carabobo');
INSERT INTO PuntoAnclaje (escalaVisualizacion, rotacion, azimut, latitud, longitud, altitud, inclinacion, radio, codRecurso3D, nombreH, nombreP, nombreM, nombreE)
    VALUES (1.25, 0.00, 270.00, 10.246389, -67.596111, 1.60, 0.00, 30.00, 'RA_MAUSOLEO_MARACAY_3D', 'Mausoleo del Libertador en Maracay', 'Pedro Maria Freites', 'Girardot', 'Aragua');
INSERT INTO PuntoAnclaje (escalaVisualizacion, rotacion, azimut, latitud, longitud, altitud, inclinacion, radio, codRecurso3D, nombreH, nombreP, nombreM, nombreE)
    VALUES (1.35, 0.00, 90.00, 10.136667, -64.686111, 2.00, 0.00, 35.00, 'RA_CASA_FUERTE_BARCELONA_3D', 'Casa Fuerte de Barcelona', 'El Carmen', 'Simon Bolivar', 'Anzoategui');
INSERT INTO PuntoAnclaje (escalaVisualizacion, rotacion, azimut, latitud, longitud, altitud, inclinacion, radio, codRecurso3D, nombreH, nombreP, nombreM, nombreE)
    VALUES (1.15, 0.00, 160.00, 7.767500, -72.224444, 1.80, 0.00, 28.00, 'RA_CATEDRAL_SAN_CRISTOBAL_3D', 'Catedral de San Cristobal', 'La Concordia', 'San Cristobal', 'Tachira');
INSERT INTO PuntoAnclaje (escalaVisualizacion, rotacion, azimut, latitud, longitud, altitud, inclinacion, radio, codRecurso3D, nombreH, nombreP, nombreM, nombreE)
    VALUES (1.70, 20.00, 45.00, 11.036389, -63.865278, 3.00, -5.00, 50.00, 'RA_CASTILLO_SANTA_ROSA_3D', 'Castillo Santa Rosa', 'La Asuncion', 'Arismendi', 'Nueva Esparta');
INSERT INTO PuntoAnclaje (escalaVisualizacion, rotacion, azimut, latitud, longitud, altitud, inclinacion, radio, codRecurso3D, nombreH, nombreP, nombreM, nombreE)
    VALUES (2.00, 0.00, 30.00, 5.424167, -61.216389, 1.50, 0.00, 70.00, 'RA_SALTO_KAMA_MERU_3D', 'Salto Kama Meru', 'Santa Elena de Uairen', 'Gran Sabana', 'Bolivar');
INSERT INTO PuntoAnclaje (escalaVisualizacion, rotacion, azimut, latitud, longitud, altitud, inclinacion, radio, codRecurso3D, nombreH, nombreP, nombreM, nombreE)
    VALUES (1.90, 0.00, 75.00, 11.456111, -69.683056, 1.20, 0.00, 80.00, 'RA_MEDANOS_CORO_3D', 'Monumento Natural M?danos de Coro', 'Judibana', 'Los Taques', 'Falcon');

-- 9. EVENTOS Y SEDES (Regla 8: todo evento tiene al menos un hito como sede)
DECLARE
    v_idE NUMBER;
BEGIN
    INSERT INTO Evento (nombre, descripcion, fechaInicio, fechaFin)
    VALUES ('Festival de Patrimonio de Caracas',
            'Jornada de puertas abiertas en hitos historicos del centro de Caracas.',
            DATE '2026-11-20', DATE '2026-11-22')
    RETURNING idE INTO v_idE;
    INSERT INTO esSedeDe (idE, nombreH, nombreP, nombreM, nombreE) VALUES (v_idE, 'Plaza Bolivar de Caracas', 'Catedral', 'Libertador', 'Distrito Capital');
    INSERT INTO esSedeDe (idE, nombreH, nombreP, nombreM, nombreE) VALUES (v_idE, 'Panteon Nacional', 'Altagracia', 'Libertador', 'Distrito Capital');
    INSERT INTO esSedeDe (idE, nombreH, nombreP, nombreM, nombreE) VALUES (v_idE, 'Casa Natal del Libertador', 'Catedral', 'Libertador', 'Distrito Capital');

    INSERT INTO Evento (nombre, descripcion, fechaInicio, fechaFin)
    VALUES ('Ruta de los Castillos de Nueva Esparta',
            'Recorrido guiado por las fortificaciones coloniales de la isla.',
            DATE '2026-12-05', DATE '2026-12-06')
    RETURNING idE INTO v_idE;
    INSERT INTO esSedeDe (idE, nombreH, nombreP, nombreM, nombreE) VALUES (v_idE, 'Castillo San Carlos de Borromeo', 'Pampatar', 'Maneiro', 'Nueva Esparta');
    INSERT INTO esSedeDe (idE, nombreH, nombreP, nombreM, nombreE) VALUES (v_idE, 'Castillo Santa Rosa', 'La Asuncion', 'Arismendi', 'Nueva Esparta');

    INSERT INTO Evento (nombre, descripcion, fechaInicio, fechaFin)
    VALUES ('Feria del Sol de Merida',
            'Celebracion cultural andina con desfiles y actividades turisticas.',
            DATE '2027-02-10', DATE '2027-02-15')
    RETURNING idE INTO v_idE;
    INSERT INTO esSedeDe (idE, nombreH, nombreP, nombreM, nombreE) VALUES (v_idE, 'Plaza Bolivar de Merida', 'El Sagrario', 'Libertador', 'Merida');
    INSERT INTO esSedeDe (idE, nombreH, nombreP, nombreM, nombreE) VALUES (v_idE, 'Catedral Basilica Menor de Merida', 'El Sagrario', 'Libertador', 'Merida');

    INSERT INTO Evento (nombre, descripcion, fechaInicio, fechaFin)
    VALUES ('Jornadas de Historia Carabobena',
            'Conmemoracion de la Batalla de Carabobo con actos civicos y recreaciones.',
            DATE '2027-06-24', DATE '2027-06-24')
    RETURNING idE INTO v_idE;
    INSERT INTO esSedeDe (idE, nombreH, nombreP, nombreM, nombreE) VALUES (v_idE, 'Campo de Carabobo', 'San Blas', 'Valencia', 'Carabobo');
    INSERT INTO esSedeDe (idE, nombreH, nombreP, nombreM, nombreE) VALUES (v_idE, 'Plaza Bolivar de Valencia', 'Catedral', 'Valencia', 'Carabobo');

    INSERT INTO Evento (nombre, descripcion, fechaInicio, fechaFin)
    VALUES ('Festival de la Divina Pastora',
            'Procesion y actividades religiosas y culturales en Barquisimeto.',
            DATE '2027-01-14', DATE '2027-01-14')
    RETURNING idE INTO v_idE;
    INSERT INTO esSedeDe (idE, nombreH, nombreP, nombreM, nombreE) VALUES (v_idE, 'Catedral de Barquisimeto', 'Catedral', 'Iribarren', 'Lara');
    INSERT INTO esSedeDe (idE, nombreH, nombreP, nombreM, nombreE) VALUES (v_idE, 'Monumento al Sol Naciente', 'Concepcion', 'Iribarren', 'Lara');

    INSERT INTO Evento (nombre, descripcion, fechaInicio, fechaFin)
    VALUES ('Encuentro de Patrimonio del Caribe',
            'Muestra de patrimonio costero y fortificaciones coloniales.',
            DATE '2027-04-18', DATE '2027-04-20')
    RETURNING idE INTO v_idE;
    INSERT INTO esSedeDe (idE, nombreH, nombreP, nombreM, nombreE) VALUES (v_idE, 'Fortin Solano', 'Urbana San Jose', 'Puerto Cabello', 'Carabobo');
    INSERT INTO esSedeDe (idE, nombreH, nombreP, nombreM, nombreE) VALUES (v_idE, 'Centro Historico de Coro', 'Santa Ana', 'Miranda', 'Falcon');

    INSERT INTO Evento (nombre, descripcion, fechaInicio, fechaFin)
    VALUES ('Festival de Sabana y Tepuy',
            'Eventos ecoturisticos en la Gran Sabana.',
            DATE '2027-08-05', DATE '2027-08-07')
    RETURNING idE INTO v_idE;
    INSERT INTO esSedeDe (idE, nombreH, nombreP, nombreM, nombreE) VALUES (v_idE, 'Laguna de Canaima', 'Canaima', 'Gran Sabana', 'Bolivar');
    INSERT INTO esSedeDe (idE, nombreH, nombreP, nombreM, nombreE) VALUES (v_idE, 'Salto Kama Meru', 'Santa Elena de Uairen', 'Gran Sabana', 'Bolivar');

    INSERT INTO Evento (nombre, descripcion, fechaInicio, fechaFin)
    VALUES ('Semana Santa en los Andes',
            'Recorrido religioso y cultural por templos tachirenses.',
            DATE '2027-03-28', DATE '2027-04-04')
    RETURNING idE INTO v_idE;
    INSERT INTO esSedeDe (idE, nombreH, nombreP, nombreM, nombreE) VALUES (v_idE, 'Catedral de San Cristobal', 'La Concordia', 'San Cristobal', 'Tachira');
    INSERT INTO esSedeDe (idE, nombreH, nombreP, nombreM, nombreE) VALUES (v_idE, 'Basilica de Nuestra Senora de la Consolacion', 'T?riba', 'Cardenas', 'Tachira');
END;
/

COMMIT;

-- ==================== ARCHIVO: 05_datos_prueba_m2.sql ====================

SET SERVEROUTPUT ON;

INSERT INTO Estado (nombreE) VALUES ('Distrito Capital');

INSERT INTO Municipio (nombreM, nombreE)
VALUES ('Libertador', 'Distrito Capital');

INSERT INTO Parroquia (nombreP, nombreM, nombreE)
VALUES ('Catedral', 'Libertador', 'Distrito Capital');
INSERT INTO Parroquia (nombreP, nombreM, nombreE)
VALUES ('Altagracia', 'Libertador', 'Distrito Capital');
INSERT INTO Parroquia (nombreP, nombreM, nombreE)
VALUES ('San Agustin', 'Libertador', 'Distrito Capital');
INSERT INTO Parroquia (nombreP, nombreM, nombreE)
VALUES ('San Bernardino', 'Libertador', 'Distrito Capital');

INSERT INTO Hito (nombreH, nombreP, nombreM, nombreE, estadoOperativo, libreAcceso, latitud, longitud, elevacion)
VALUES ('Plaza Bolivar', 'Catedral', 'Libertador', 'Distrito Capital', 'operativo', 'S', 10.506083, -66.914639, 900.00);

INSERT INTO Hito (nombreH, nombreP, nombreM, nombreE, estadoOperativo, libreAcceso, latitud, longitud, elevacion)
VALUES ('Panteon Nacional', 'Altagracia', 'Libertador', 'Distrito Capital', 'operativo', 'S', 10.511944, -66.912222, 920.00);

INSERT INTO Hito (nombreH, nombreP, nombreM, nombreE, estadoOperativo, libreAcceso, latitud, longitud, elevacion)
VALUES ('Teatro Teresa Carreno', 'San Agustin', 'Libertador', 'Distrito Capital', 'operativo', 'N', 10.499167, -66.898889, 895.00);

INSERT INTO Hito (nombreH, nombreP, nombreM, nombreE, estadoOperativo, libreAcceso, latitud, longitud, elevacion)
VALUES ('Teleferico Warairarepano', 'San Bernardino', 'Libertador', 'Distrito Capital', 'operativo', 'N', 10.525000, -66.885000, 1020.00);

-- M3: Usuario -> Visitante / Guia / Institucion (+ usuario 4 sin esos roles para probar rechazo)
INSERT INTO Usuario (id, contrasena) VALUES (1, 'pass_vis123');
INSERT INTO Usuario (id, contrasena) VALUES (2, 'pass_guia123');
INSERT INTO Usuario (id, contrasena) VALUES (3, 'pass_inst123');
INSERT INTO Usuario (id, contrasena) VALUES (4, 'pass_com123');

INSERT INTO Visitante (docIdentidad, nombres, apellidos, idUsuario)
VALUES ('V-20111222', 'Maria', 'Perez', 1);

INSERT INTO Guia (codLicencia, nroRegistro, tarifa, idUsuario)
VALUES ('LIC-001', 'REG-001', 25.00, 2);

INSERT INTO Institucion (rifI, denomOf, idUsuario)
VALUES ('G-20000001-1', 'Instituto Nacional de Turismo Caracas', 3);

COMMIT;

DECLARE
    v_via_plana   NUMBER;
    v_via_montana NUMBER;
    v_via_cerrada NUMBER;
    v_inc_vis     NUMBER;
    v_inc_inst    NUMBER;
    v_rec_1       NUMBER;
BEGIN
    -- 1. VIAS 
    sp_registrar_via(
        p_nombre           => 'Av. Universidad',
        p_tipo             => 'avenida urbana',
        p_condicionTerreno => 'pavimentada plana',
        p_longitud         => -66.914600,
        p_latitud          => 10.506100,
        p_elevacion        => 900.50,
        p_modo_inicial     => 'autobus',
        p_idV_out          => v_via_plana
    );

    sp_registrar_via(
        p_nombre           => 'Subida Sabas Nieves',
        p_tipo             => 'sendero',
        p_condicionTerreno => 'escalinata empinada',
        p_longitud         => -66.849000,
        p_latitud          => 10.528000,
        p_elevacion        => 1350.00,
        p_modo_inicial     => 'peatonal',
        p_idV_out          => v_via_montana
    );

    sp_registrar_via(
        p_nombre           => 'Calle Secundaria Oeste',
        p_tipo             => 'calle',
        p_condicionTerreno => 'asfalto irregular',
        p_longitud         => -66.920000,
        p_latitud          => 10.501000,
        p_elevacion        => 890.00,
        p_modo_inicial     => 'autobus',
        p_idV_out          => v_via_cerrada
    );
    sp_actualizar_via(v_via_cerrada, 'cierre total por mantenimiento', 'asfalto irregular');

    -- 2. PARADAS DE TRANSPORTE 
    sp_registrar_parada(
        p_codPT             => 'PT-CAP-01',
        p_nombrePT          => 'Estacion Capitolio',
        p_modalidad         => 'metro',
        p_tarifaBasica      => 10.00,
        p_nivelDiscapacidad => 'alta',
        p_longitud          => -66.916000,
        p_latitud           => 10.505500,
        p_elevacion         => 900.00,
        p_frecuencia        => 6,
        p_capacidadAforo    => 300,
        p_apertura          => '05:30',
        p_cierre            => '23:00',
        p_idV               => v_via_plana,
        p_equipamiento      => 'rampa y ascensor'
    );

    sp_registrar_parada(
        p_codPT             => 'PT-ALT-02',
        p_nombrePT          => 'Parada Altamira Norte',
        p_modalidad         => 'autobus',
        p_tarifaBasica      => 15.00,
        p_nivelDiscapacidad => 'baja',
        p_longitud          => -66.850000,
        p_latitud           => 10.520000,
        p_elevacion         => 980.00,
        p_frecuencia        => 20,
        p_capacidadAforo    => 40,
        p_apertura          => '06:00',
        p_cierre            => '20:00',
        p_idV               => v_via_montana,
        p_equipamiento      => 'techo y banca'
    );

    INSERT INTO AllegadaA (codPT, nombreH, nombreP, nombreMH, nombreEH)
    VALUES ('PT-CAP-01', 'Plaza Bolivar', 'Catedral', 'Libertador', 'Distrito Capital');

    -- 3. RUTA FIJA + HITOS + REORDEN + GUIA + TRANSBORDO
    sp_crear_ruta_fija(
        p_nombreR         => 'Circuito Historico Centro',
        p_nombreM         => 'Libertador',
        p_nombreE         => 'Distrito Capital',
        p_duracion        => 90,
        p_mejorHoraInicio => '09:00',
        p_nivelDificultad => 'bajo',
        p_idV             => v_via_plana,
        p_hito1           => 'Plaza Bolivar',
        p_parroquia1      => 'Catedral',
        p_hito2           => 'Panteon Nacional',
        p_parroquia2      => 'Altagracia'
    );

    sp_agregar_hito_ruta(
        'Circuito Historico Centro', 'Libertador', 'Distrito Capital',
        'Teatro Teresa Carreno', 'San Agustin', 'Libertador', 'Distrito Capital'
    );
    sp_reordenar_hito_ruta('Circuito Historico Centro', 'Libertador', 'Distrito Capital', 2, 3);
    sp_quitar_hito_ruta('Circuito Historico Centro', 'Libertador', 'Distrito Capital', 2);
    sp_agregar_hito_ruta(
        'Circuito Historico Centro', 'Libertador', 'Distrito Capital',
        'Teatro Teresa Carreno', 'San Agustin', 'Libertador', 'Distrito Capital'
    );

    sp_asignar_guia_ruta('LIC-001', 'REG-001', 'Circuito Historico Centro', 'Libertador', 'Distrito Capital');

    INSERT INTO EsTransbordoDe (codPT, nombreR, nombreM, nombreE)
    VALUES ('PT-CAP-01', 'Circuito Historico Centro', 'Libertador', 'Distrito Capital');

    -- 4. RUTA DINAMICA 
    sp_crear_ruta_dinamica(
        p_nombreR         => 'Ascenso Express Avila',
        p_nombreM         => 'Libertador',
        p_nombreE         => 'Distrito Capital',
        p_docIdentidadVis => 'V-20111222',
        p_duracion        => 150,
        p_mejorHoraInicio => '07:00',
        p_nivelDificultad => 'alto',
        p_prefTransporte  => 'caminata',
        p_idV             => v_via_montana,
        p_hito1           => 'Teatro Teresa Carreno',
        p_parroquia1      => 'San Agustin',
        p_hito2           => 'Teleferico Warairarepano',
        p_parroquia2      => 'San Bernardino'
    );

    -- Ruta dinamica temporal para probar eliminacion sin recorridos
    sp_crear_ruta_dinamica(
        p_nombreR         => 'Ruta Temporal Borrable',
        p_nombreM         => 'Libertador',
        p_nombreE         => 'Distrito Capital',
        p_docIdentidadVis => 'V-20111222',
        p_duracion        => 45,
        p_mejorHoraInicio => '10:00',
        p_nivelDificultad => 'bajo',
        p_prefTransporte  => 'metro',
        p_idV             => v_via_plana,
        p_hito1           => 'Plaza Bolivar',
        p_parroquia1      => 'Catedral',
        p_hito2           => 'Panteon Nacional',
        p_parroquia2      => 'Altagracia'
    );
    sp_eliminar_ruta_dinamica('Ruta Temporal Borrable', 'Libertador', 'Distrito Capital');

    -- 5. INCIDENCIAS
    -- Reportada por Visitante -> preliminar -> verificada -> prorrogada -> cerrada
    sp_reportar_incidencia(
        p_descripcion             => 'Bache en canal derecho frente a la plaza',
        p_fechaEstimadaResolucion => SYSDATE + 3,
        p_nivelSeveridad          => 'medio',
        p_idUsuario               => 1,
        p_idV                     => v_via_plana,
        p_numReporte_out          => v_inc_vis
    );
    sp_verificar_incidencia(v_inc_vis, 'G-20000001-1', 'medio');
    sp_prorrogar_incidencia(v_inc_vis, SYSDATE + 7, 'Espera de asfalto por lluvias');
    sp_cerrar_incidencia(v_inc_vis, 'G-20000001-1');

    -- Reportada por Institucion sobre Hito -> nace 'activo'
    sp_reportar_incidencia(
        p_descripcion             => 'Mantenimiento preventivo de guayas del teleferico',
        p_fechaEstimadaResolucion => SYSDATE + 5,
        p_nivelSeveridad          => 'critico',
        p_idUsuario               => 3,
        p_nombreH                 => 'Teleferico Warairarepano',
        p_nombreP                 => 'San Bernardino',
        p_nombreMH                => 'Libertador',
        p_nombreEH                => 'Distrito Capital',
        p_numReporte_out          => v_inc_inst
    );

    -- 6. RECORRIDO
    sp_iniciar_recorrido(
        p_nombreR         => 'Circuito Historico Centro',
        p_nombreM         => 'Libertador',
        p_nombreE         => 'Distrito Capital',
        p_docIdentidadVis => 'V-20111222',
        p_idR_out         => v_rec_1
    );
    sp_completar_recorrido(v_rec_1);

    COMMIT;
END;
/

-- PARTE C: VERIFICACION DE LAS 5 FUNCIONES
SELECT nombreR,
       duracion,
       nivelDificultad,
       fn_ruta_operativa(nombreR, nombreM, nombreE)                            AS operativa,
       fn_contar_incidencias_ruta(nombreR, nombreM, nombreE)                   AS incidencias,
       fn_ruta_accesible(nombreR, nombreM, nombreE)                            AS accesible,
       fn_puntuacion_recomendacion(nombreR, nombreM, nombreE, 180, 'N', 'bajo') AS score_180,
       fn_puntuacion_recomendacion(nombreR, nombreM, nombreE, 120, 'S', 'bajo') AS score_120_acc
FROM Ruta;

SELECT codPT,
       modalidad,
       frecuencia,
       fn_tiempo_llegada_parada(codPT, 2.5) AS min_estimados_2_5km
FROM ParadaTransporte;

-- ==================== ARCHIVO: 06_reportes_m1.sql ====================

-- =====================================================================
-- RutasVenezuela - MODULO 1: Hitos, Territorio y Realidad Aumentada
-- Responsable: Juan Gonzalez
-- Script 6: Vistas para Reportes (RP-01 a RP-03) y Consultas Clave (M1)
-- =====================================================================

-- ---------------------------------------------------------------------
-- RP-01: Afluencia de visitantes por hito, estado y mes
-- Cruza Hito (M1) con SeConformaPor y Recorrido (M2).
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_rp01_afluencia_hitos AS
SELECT h.nombreE                                                             AS estado,
       h.nombreM                                                             AS municipio,
       h.nombreP                                                             AS parroquia,
       h.nombreH                                                             AS hito,
       h.estadoOperativo                                                     AS estado_operativo,
       NVL(TO_CHAR(TRUNC(r.fechaInicio, 'MM'), 'YYYY-MM'), 'SIN_RECORRIDOS') AS mes,
       COUNT(r.idR)                                                          AS total_visitas,
       COUNT(DISTINCT r.docIdentidadVis)                                     AS visitantes_unicos
FROM Hito h
LEFT JOIN SeConformaPor sc
    ON sc.nombreH  = h.nombreH
    AND sc.nombreP  = h.nombreP
    AND sc.nombreMH = h.nombreM
    AND sc.nombreEH = h.nombreE
LEFT JOIN Recorrido r
    ON r.nombreR = sc.nombreR
    AND r.nombreM = sc.nombreM
    AND r.nombreE = sc.nombreE
GROUP BY h.nombreE,
         h.nombreM,
         h.nombreP,
         h.nombreH,
         h.estadoOperativo,
         NVL(TO_CHAR(TRUNC(r.fechaInicio, 'MM'), 'YYYY-MM'), 'SIN_RECORRIDOS');

-- ---------------------------------------------------------------------
-- RP-02: Estado de conservacion de los hitos
-- Muestra estado operativo actual, incidencias historicas y activas,
-- y dias acumulados sin servicio o en atencion.
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_rp02_conservacion_hitos AS
SELECT h.nombreE                                                     AS estado,
       h.nombreM                                                     AS municipio,
       h.nombreP                                                     AS parroquia,
       h.nombreH                                                     AS hito,
       h.estadoOperativo                                             AS estado_operativo,
       COUNT(i.numReporte)                                           AS total_incidencias,
       SUM(CASE WHEN i.estadoOperativo = 'activo' THEN 1 ELSE 0 END) AS incidencias_activas,
       ROUND(NVL(SUM(
           CASE
               WHEN i.fechaCierre IS NOT NULL THEN (i.fechaCierre - i.fechaDeteccion)
               WHEN i.estadoOperativo = 'activo' THEN (SYSDATE - i.fechaDeteccion)
               ELSE 0
           END
       ), 0), 1)                                                     AS dias_sin_servicio,
       MAX(i.fechaDeteccion)                                         AS ultima_incidencia
FROM Hito h
LEFT JOIN Incidencia i
    ON i.nombreH  = h.nombreH
    AND i.nombreP  = h.nombreP
    AND i.nombreMH = h.nombreM
    AND i.nombreEH = h.nombreE
GROUP BY h.nombreE,
         h.nombreM,
         h.nombreP,
         h.nombreH,
         h.estadoOperativo;

-- ---------------------------------------------------------------------
-- RP-03: Hitos sin ninguna ruta asociada
-- Usa subconsulta unicamente en la clausula WHERE (NOT EXISTS).
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_rp03_hitos_sin_ruta AS
SELECT h.nombreE                                                           AS estado,
       h.nombreM                                                           AS municipio,
       h.nombreP                                                           AS parroquia,
       h.nombreH                                                           AS hito,
       h.estadoOperativo                                                   AS estado_operativo,
       h.libreAcceso                                                       AS libre_acceso,
       h.latitud,
       h.longitud,
       h.elevacion,
       LISTAGG(DISTINCT p.nombreC, ', ') WITHIN GROUP (ORDER BY p.nombreC) AS categorias,
       COUNT(DISTINCT pa.idAnclaje)                                        AS anclajes_ra
FROM Hito h
LEFT JOIN Pertenece p
    ON p.nombreH = h.nombreH
    AND p.nombreP = h.nombreP
    AND p.nombreM = h.nombreM
    AND p.nombreE = h.nombreE
LEFT JOIN PuntoAnclaje pa
    ON pa.nombreH = h.nombreH
    AND pa.nombreP = h.nombreP
    AND pa.nombreM = h.nombreM
    AND pa.nombreE = h.nombreE
WHERE NOT EXISTS (
    SELECT 1
    FROM SeConformaPor sc
    WHERE sc.nombreH  = h.nombreH
        AND sc.nombreP  = h.nombreP
        AND sc.nombreMH = h.nombreM
        AND sc.nombreEH = h.nombreE
)
GROUP BY h.nombreE,
         h.nombreM,
         h.nombreP,
         h.nombreH,
         h.estadoOperativo,
         h.libreAcceso,
         h.latitud,
         h.longitud,
         h.elevacion;

-- ---------------------------------------------------------------------
-- Vista de apoyo RF-05 / RF-06: Ficha integral de hitos
-- Sin subconsultas en SELECT ni FROM: todo resuelto con LEFT JOIN.
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_ficha_hitos AS
SELECT h.nombreH,
       h.nombreP,
       h.nombreM,
       h.nombreE,
       h.estadoOperativo,
       h.libreAcceso,
       fn_hito_disponible_hoy(h.nombreH, h.nombreP, h.nombreM, h.nombreE)   AS disponible_ahora,
       h.latitud,
       h.longitud,
       h.elevacion,
       LISTAGG(DISTINCT p.nombreC, ', ') WITHIN GROUP (ORDER BY p.nombreC)  AS categorias,
       COUNT(DISTINCT pa.idAnclaje)                                         AS total_anclajes_ra,
       COUNT(DISTINCT sc.nombreR || '|' || sc.nombreM || '|' || sc.nombreE) AS total_rutas
FROM Hito h
LEFT JOIN Pertenece p
    ON p.nombreH = h.nombreH
    AND p.nombreP = h.nombreP
    AND p.nombreM = h.nombreM
    AND p.nombreE = h.nombreE
LEFT JOIN PuntoAnclaje pa
    ON pa.nombreH = h.nombreH
    AND pa.nombreP = h.nombreP
    AND pa.nombreM = h.nombreM
    AND pa.nombreE = h.nombreE
LEFT JOIN SeConformaPor sc
    ON sc.nombreH  = h.nombreH
    AND sc.nombreP  = h.nombreP
    AND sc.nombreMH = h.nombreM
    AND sc.nombreEH = h.nombreE
GROUP BY h.nombreH,
         h.nombreP,
         h.nombreM,
         h.nombreE,
         h.estadoOperativo,
         h.libreAcceso,
         h.latitud,
         h.longitud,
         h.elevacion;

-- ==================== ARCHIVO: 07_indices_m1.sql ====================

-- =====================================================================
-- RutasVenezuela - MODULO 1: Hitos, Territorio y Realidad Aumentada
-- Responsable: Juan Gonzalez
-- Script 7: Indices de apoyo (M1)
-- =====================================================================

-- Limpieza previa: permite re-ejecutar el script sin ORA-00955.
-- Incluye indices retirados para que una ejecucion previa no los deje activos.
BEGIN
    FOR i IN (SELECT column_value AS nombre FROM TABLE(sys.odcivarchar2list(
                'IDX_HITO_ESTADO_OP', 'IDX_HITO_NOMBRE_LOWER',
                'IDX_HITO_UBICACION', 'IDX_HITO_PARROQUIA',
                'IDX_HORARIO_HITO', 'IDX_ANCLAJE_HITO',
                'IDX_ESSEDE_HITO'))) LOOP
    BEGIN
        EXECUTE IMMEDIATE 'DROP INDEX ' || i.nombre;
    EXCEPTION
        WHEN OTHERS THEN
        IF SQLCODE != -1418 THEN RAISE; END IF;  -- ORA-01418: indice no existe
    END;
    END LOOP;
END;
/

-- 1. Acelera filtros jerarquicos Estado -> Municipio -> Parroquia (RF-06)
-- (En pk_hito el orden empieza por nombreH, asi que filtrar por nombreE/nombreM no usa la PK)
CREATE INDEX idx_hito_ubicacion
    ON Hito (nombreE, nombreM, nombreP);

-- 2. Cubre la FK fk_hito_parroquia y filtros por parroquia (RF-06)
-- Oracle necesita las columnas hijas en el orden de la FK para evitar un
-- full scan de Hito al actualizar/eliminar una Parroquia.
CREATE INDEX idx_hito_parroquia
    ON Hito (nombreP, nombreM, nombreE);

-- 3. Acelera el JOIN entre Hito y PuntoAnclaje y el cascade de la FK (RF-04)
-- (Oracle no indexa las FKs automaticamente)
CREATE INDEX idx_anclaje_hito
    ON PuntoAnclaje (nombreH, nombreP, nombreM, nombreE);

-- 4. Acelera el JOIN Hito -> Horario, el cascade de la FK y la funcion
-- fn_hito_disponible_hoy, que consulta Horario por hito y dia (RF-06).
CREATE INDEX idx_horario_hito
    ON Horario (nombreH, nombreP, nombreM, nombreE, dia);

-- 5. Cubre la FK esSedeDe -> Hito y las consultas de sedes por hito (Regla 8)
CREATE INDEX idx_essede_hito
    ON esSedeDe (nombreH, nombreP, nombreM, nombreE);

-- Notas:
-- * No se crea indice sobre estadoOperativo por su baja cardinalidad (4 valores).
--   Si en el futuro se justifica, validarlo con EXPLAIN PLAN y evaluar un indice
--   bitmap, cuidando el costo sobre las operaciones DML.
-- * No se crea indice sobre LOWER(nombreH) porque las busquedas actuales usan
--   LIKE '%texto%' (wildcard inicial); ese indice no se utilizaria.

