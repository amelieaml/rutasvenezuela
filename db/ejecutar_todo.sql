-- =====================================================================
-- RutasVenezuela - SCRIPT DE EJECUCION COMPLETA (M1 + M2 + M3)
-- =====================================================================

SET SERVEROUTPUT ON;
SET DEFINE OFF;

-- PASO 0: Limpiar datos existentes
BEGIN
    FOR t IN (SELECT column_value AS nombre FROM TABLE(sys.odcivarchar2list(
                -- 1) Tablas operativas de M3
                'PASAPOR', 'EVALUACION', 'CREDENCIALACCESO',
                'CANJEA', 'INCLUYE', 'EXPERIENCIA',
                -- 2) Tablas de M2
                'INCIDENCIA', 'RECORRIDO', 'ADSCRIBE',
                'ESTRANSBORDODE', 'SEDESPLEGAEN', 'SECONFORMAPOR',
                'PREFTRANSPORTE', 'RUTADINAMICA', 'RUTAFIJA', 'RUTA',
                'ALLEGADAA', 'LOCALIZADAEN', 'EQUIPAMIENTO',
                'PARADATRANSPORTE', 'MODOS', 'VIA',
                -- 3) Tablas de actores de M3
                'IDIOMAS', 'ESPECIALIDADES', 'COMERCIO',
                'GUIA', 'EACCESIBILIDAD', 'VISITANTE',
                'INSTITUCION', 'USUARIO',
                -- 4) Tablas de M1
                'ESSEDEDE', 'EVENTO', 'PUNTOANCLAJE', 'PERTENECE',
                'CATEGORIA', 'HORARIO', 'HITO', 'PARROQUIA',
                'MUNICIPIO', 'ESTADO'))) LOOP
        BEGIN
            EXECUTE IMMEDIATE 'DROP TABLE ' || t.nombre || ' CASCADE CONSTRAINTS PURGE';
        EXCEPTION
            WHEN OTHERS THEN
                IF SQLCODE != -942 THEN RAISE; END IF;
        END;
    END LOOP;
END;
/


-- PASO 1: Creacion de TABLAS
@@m1/01_tablas_m1.sql
@@m3/01a_tablas_m3_actores.sql
@@m2/01_tablas_m2.sql
@@m3/01b_tablas_m3_operaciones.sql

-- PASO 2: Triggers
@@m1/02_triggers_m1.sql
@@m2/02_triggers_m2.sql
@@m3/02_triggers_m3.sql

-- PASO 3: Procedimientos almacenados y Funciones
@@m1/03_procedimientos_m1.sql
@@m2/03_procedimientos_m2.sql
@@m3/03_procedimientos_m3.sql

@@m1/04_funciones_m1.sql
@@m2/04_funciones_m2.sql

-- PASO 4: Vistas de Reportes

-- PASO 5: Verificar que no haya objetos INVALID en el esquema
SELECT object_type, object_name, status
FROM user_objects
WHERE status <> 'VALID'
ORDER BY object_type, object_name;

-- PASO 6: Carga completa de datos de prueba en TODAS las tablas
@@tests/datos.sql
