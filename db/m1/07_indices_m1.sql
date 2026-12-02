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
