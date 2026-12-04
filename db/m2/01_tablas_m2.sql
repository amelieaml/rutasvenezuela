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

-- Hace una excepcion a la restriccion unica de orden para permitir reordenamiento en sp_reordenar_hito_ruta
BEGIN
    EXECUTE IMMEDIATE 'ALTER TABLE SeConformaPor DROP CONSTRAINT uq_seconformapor_orden';
EXCEPTION
    WHEN OTHERS THEN NULL;
END;
/
ALTER TABLE SeConformaPor ADD CONSTRAINT uq_seconformapor_orden
    UNIQUE (nombreR, nombreM, nombreE, orden) DEFERRABLE INITIALLY DEFERRED;