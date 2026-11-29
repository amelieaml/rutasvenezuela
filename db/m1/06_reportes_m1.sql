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