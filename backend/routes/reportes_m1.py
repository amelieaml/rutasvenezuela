from flask import Blueprint, jsonify, request
from backend.db import OracleDatabaseError, db
from backend.validation import parse_date

bp = Blueprint("reportes_m1", __name__, url_prefix="/api/reportes")


def _query_view_or_fallback(sql_view: str, sql_fallback: str, binds: dict):
    try:
        return db.query(sql_view, binds)
    except OracleDatabaseError as err:
        if err.ora_code == "ORA-00942":
            return db.query(sql_fallback, binds)
        raise


@bp.get("/rp01")
def get_rp01():
    estado = request.args.get("estado")
    mes = request.args.get("mes")
    conds = []
    binds = {}
    if estado:
        conds.append("estado = :estado")
        binds["estado"] = estado
    if mes:
        conds.append("mes = :mes")
        binds["mes"] = mes
    where = f"WHERE {' AND '.join(conds)}" if conds else ""

    sql_view = f"""
        SELECT estado AS "estado",
               municipio AS "municipio",
               parroquia AS "parroquia",
               hito AS "hito",
               estado_operativo AS "estadoOperativo",
               mes AS "mes",
               total_visitas AS "totalVisitas",
               visitantes_unicos AS "visitantesUnicos"
        FROM vw_rp01_afluencia_hitos
        {where}
        ORDER BY total_visitas DESC, hito ASC
        """
    sql_fallback = f"""
        SELECT estado AS "estado",
               municipio AS "municipio",
               parroquia AS "parroquia",
               hito AS "hito",
               estado_operativo AS "estadoOperativo",
               mes AS "mes",
               total_visitas AS "totalVisitas",
               visitantes_unicos AS "visitantesUnicos"
        FROM (
            SELECT h.nombreE AS estado,
                   h.nombreM AS municipio,
                   h.nombreP AS parroquia,
                   h.nombreH AS hito,
                   h.estadoOperativo AS estado_operativo,
                   COALESCE(TO_CHAR(TRUNC(r.fechaInicio, 'MM'), 'YYYY-MM'), 'SIN_RECORRIDOS') AS mes,
                   COUNT(r.idR) AS total_visitas,
                   COUNT(DISTINCT r.docIdentidadVis) AS visitantes_unicos
            FROM Hito h
            LEFT JOIN SeConformaPor sc
              ON sc.nombreH = h.nombreH AND sc.nombreP = h.nombreP
             AND sc.nombreMH = h.nombreM AND sc.nombreEH = h.nombreE
            LEFT JOIN Recorrido r
              ON r.nombreR = sc.nombreR AND r.nombreM = sc.nombreM AND r.nombreE = sc.nombreE
            GROUP BY h.nombreE, h.nombreM, h.nombreP, h.nombreH, h.estadoOperativo,
                     COALESCE(TO_CHAR(TRUNC(r.fechaInicio, 'MM'), 'YYYY-MM'), 'SIN_RECORRIDOS')
        )
        {where}
        ORDER BY total_visitas DESC, hito ASC
        """
    return jsonify(_query_view_or_fallback(sql_view, sql_fallback, binds))


@bp.get("/rp02")
def get_rp02():
    estado_op = request.args.get("estadoOperativo")
    estado = request.args.get("estado")
    municipio = request.args.get("municipio")
    conds = []
    binds = {}
    if estado_op:
        conds.append("estado_operativo = :estadoOp")
        binds["estadoOp"] = estado_op
    if estado:
        conds.append("estado = :estado")
        binds["estado"] = estado
    if municipio:
        conds.append("municipio = :municipio")
        binds["municipio"] = municipio
    where = f"WHERE {' AND '.join(conds)}" if conds else ""

    sql_view = f"""
        SELECT estado AS "estado",
               municipio AS "municipio",
               parroquia AS "parroquia",
               hito AS "hito",
               estado_operativo AS "estadoOperativo",
               total_incidencias AS "totalIncidencias",
               incidencias_activas AS "incidenciasActivas",
               dias_sin_servicio AS "diasSinServicio",
               TO_CHAR(ultima_incidencia, 'YYYY-MM-DD') AS "ultimaIncidencia"
        FROM vw_rp02_conservacion_hitos
        {where}
        ORDER BY dias_sin_servicio DESC, incidencias_activas DESC, hito ASC
        """
    sql_fallback = f"""
        SELECT estado AS "estado",
               municipio AS "municipio",
               parroquia AS "parroquia",
               hito AS "hito",
               estado_operativo AS "estadoOperativo",
               total_incidencias AS "totalIncidencias",
               incidencias_activas AS "incidenciasActivas",
               dias_sin_servicio AS "diasSinServicio",
               TO_CHAR(ultima_incidencia, 'YYYY-MM-DD') AS "ultimaIncidencia"
        FROM (
            SELECT h.nombreE AS estado,
                   h.nombreM AS municipio,
                   h.nombreP AS parroquia,
                   h.nombreH AS hito,
                   h.estadoOperativo AS estado_operativo,
                   COUNT(i.numReporte) AS total_incidencias,
                   SUM(CASE WHEN i.estadoOperativo = 'activo' THEN 1 ELSE 0 END) AS incidencias_activas,
                   ROUND(COALESCE(SUM(
                       CASE
                           WHEN i.fechaCierre IS NOT NULL THEN (i.fechaCierre - i.fechaDeteccion)
                           WHEN i.estadoOperativo = 'activo' THEN (SYSDATE - i.fechaDeteccion)
                           ELSE 0
                       END
                   ), 0), 1) AS dias_sin_servicio,
                   MAX(i.fechaDeteccion) AS ultima_incidencia
            FROM Hito h
            LEFT JOIN Incidencia i
              ON i.nombreH = h.nombreH AND i.nombreP = h.nombreP
             AND i.nombreMH = h.nombreM AND i.nombreEH = h.nombreE
            GROUP BY h.nombreE, h.nombreM, h.nombreP, h.nombreH, h.estadoOperativo
        )
        {where}
        ORDER BY dias_sin_servicio DESC, incidencias_activas DESC, hito ASC
        """
    return jsonify(_query_view_or_fallback(sql_view, sql_fallback, binds))


@bp.get("/rp03")
def get_rp03():
    estado = request.args.get("estado")
    categoria = request.args.get("categoria")
    conds = []
    binds = {}
    if estado:
        conds.append("estado = :estado")
        binds["estado"] = estado
    if categoria:
        conds.append("LOWER(COALESCE(categorias, '')) LIKE :cat")
        binds["cat"] = f"%{categoria.lower()}%"
    where = f"WHERE {' AND '.join(conds)}" if conds else ""

    sql_view = f"""
        SELECT estado AS "estado",
               municipio AS "municipio",
               parroquia AS "parroquia",
               hito AS "hito",
               estado_operativo AS "estadoOperativo",
               libre_acceso AS "libreAcceso",
               latitud AS "latitud",
               longitud AS "longitud",
               elevacion AS "elevacion",
               categorias AS "categorias",
               anclajes_ra AS "anclajesRa"
        FROM vw_rp03_hitos_sin_ruta
        {where}
        ORDER BY estado, municipio, hito
        """
    sql_fallback = f"""
        SELECT estado AS "estado",
               municipio AS "municipio",
               parroquia AS "parroquia",
               hito AS "hito",
               estado_operativo AS "estadoOperativo",
               libre_acceso AS "libreAcceso",
               latitud AS "latitud",
               longitud AS "longitud",
               elevacion AS "elevacion",
               categorias AS "categorias",
               anclajes_ra AS "anclajesRa"
        FROM (
            SELECT h.nombreE AS estado,
                   h.nombreM AS municipio,
                   h.nombreP AS parroquia,
                   h.nombreH AS hito,
                   h.estadoOperativo AS estado_operativo,
                   h.libreAcceso AS libre_acceso,
                   h.latitud,
                   h.longitud,
                   h.elevacion,
                   LISTAGG(DISTINCT p.nombreC, ', ') WITHIN GROUP (ORDER BY p.nombreC) AS categorias,
                   COUNT(DISTINCT pa.idAnclaje) AS anclajes_ra
            FROM Hito h
            LEFT JOIN Pertenece p
              ON p.nombreH = h.nombreH AND p.nombreP = h.nombreP
             AND p.nombreM = h.nombreM AND p.nombreE = h.nombreE
            LEFT JOIN PuntoAnclaje pa
              ON pa.nombreH = h.nombreH AND pa.nombreP = h.nombreP
             AND pa.nombreM = h.nombreM AND pa.nombreE = h.nombreE
            WHERE NOT EXISTS (
                SELECT 1 FROM SeConformaPor sc
                WHERE sc.nombreH = h.nombreH AND sc.nombreP = h.nombreP
                  AND sc.nombreMH = h.nombreM AND sc.nombreEH = h.nombreE
            )
            GROUP BY h.nombreE, h.nombreM, h.nombreP, h.nombreH,
                     h.estadoOperativo, h.libreAcceso, h.latitud, h.longitud, h.elevacion
        )
        {where}
        ORDER BY estado, municipio, hito
        """
    return jsonify(_query_view_or_fallback(sql_view, sql_fallback, binds))


@bp.get("/mapa-afluencia")
def get_mapa_afluencia():
    estado = request.args.get("estado")
    fecha_desde = request.args.get("fechaDesde")
    fecha_hasta = request.args.get("fechaHasta")

    conds = []
    binds = {}
    if estado:
        conds.append("f.nombreE = :estado")
        binds["estado"] = estado
    where = f"WHERE {' AND '.join(conds)}" if conds else ""

    visit_conds = []
    if fecha_desde:
        visit_conds.append("TRUNC(r.fechaInicio) >= :fechaDesde")
        binds["fechaDesde"] = parse_date(fecha_desde, "fechaDesde")
    if fecha_hasta:
        visit_conds.append("TRUNC(r.fechaInicio) <= :fechaHasta")
        binds["fechaHasta"] = parse_date(fecha_hasta, "fechaHasta")
    visit_where = f"WHERE {' AND '.join(visit_conds)}" if visit_conds else ""

    sql_view = f"""
        SELECT f.nombreH AS "nombreH",
               f.nombreP AS "nombreP",
               f.nombreM AS "nombreM",
               f.nombreE AS "nombreE",
               f.estadoOperativo AS "estadoOperativo",
               f.latitud AS "latitud",
               f.longitud AS "longitud",
               f.elevacion AS "elevacion",
               f.categorias AS "categorias",
               COALESCE(a.total_visitas, 0) AS "totalVisitas",
               COALESCE(c.incidencias_activas, 0) AS "incidenciasActivas"
        FROM vw_ficha_hitos f
        LEFT JOIN (
            SELECT sc.nombreH, sc.nombreP, sc.nombreMH AS nombreM, sc.nombreEH AS nombreE,
                   COUNT(r.idR) AS total_visitas
            FROM SeConformaPor sc
            JOIN Recorrido r
              ON r.nombreR = sc.nombreR AND r.nombreM = sc.nombreM AND r.nombreE = sc.nombreE
            {visit_where}
            GROUP BY sc.nombreH, sc.nombreP, sc.nombreMH, sc.nombreEH
        ) a
          ON a.nombreH = f.nombreH AND a.nombreP = f.nombreP
         AND a.nombreM = f.nombreM AND a.nombreE = f.nombreE
        LEFT JOIN vw_rp02_conservacion_hitos c
          ON c.hito = f.nombreH AND c.parroquia = f.nombreP
         AND c.municipio = f.nombreM AND c.estado = f.nombreE
        {where}
        ORDER BY "totalVisitas" DESC, f.nombreH ASC
        """
    sql_fallback = f"""
        SELECT f.nombreH AS "nombreH",
               f.nombreP AS "nombreP",
               f.nombreM AS "nombreM",
               f.nombreE AS "nombreE",
               f.estadoOperativo AS "estadoOperativo",
               f.latitud AS "latitud",
               f.longitud AS "longitud",
               f.elevacion AS "elevacion",
               f.categorias AS "categorias",
               COALESCE(a.total_visitas, 0) AS "totalVisitas",
               COALESCE(c.incidencias_activas, 0) AS "incidenciasActivas"
        FROM (
            SELECT h.nombreH, h.nombreP, h.nombreM, h.nombreE, h.estadoOperativo,
                   h.latitud, h.longitud, h.elevacion,
                   LISTAGG(DISTINCT p.nombreC, ', ') WITHIN GROUP (ORDER BY p.nombreC) AS categorias
            FROM Hito h
            LEFT JOIN Pertenece p
              ON p.nombreH = h.nombreH AND p.nombreP = h.nombreP
             AND p.nombreM = h.nombreM AND p.nombreE = h.nombreE
            GROUP BY h.nombreH, h.nombreP, h.nombreM, h.nombreE, h.estadoOperativo,
                     h.latitud, h.longitud, h.elevacion
        ) f
        LEFT JOIN (
            SELECT sc.nombreH, sc.nombreP, sc.nombreMH AS nombreM, sc.nombreEH AS nombreE,
                   COUNT(r.idR) AS total_visitas
            FROM SeConformaPor sc
            JOIN Recorrido r
              ON r.nombreR = sc.nombreR AND r.nombreM = sc.nombreM AND r.nombreE = sc.nombreE
            {visit_where}
            GROUP BY sc.nombreH, sc.nombreP, sc.nombreMH, sc.nombreEH
        ) a
          ON a.nombreH = f.nombreH AND a.nombreP = f.nombreP
         AND a.nombreM = f.nombreM AND a.nombreE = f.nombreE
        LEFT JOIN (
            SELECT nombreH, nombreP, nombreMH, nombreEH,
                   SUM(CASE WHEN estadoOperativo = 'activo' THEN 1 ELSE 0 END) AS incidencias_activas
            FROM Incidencia
            GROUP BY nombreH, nombreP, nombreMH, nombreEH
        ) c
          ON c.nombreH = f.nombreH AND c.nombreP = f.nombreP
         AND c.nombreMH = f.nombreM AND c.nombreEH = f.nombreE
        {where}
        ORDER BY "totalVisitas" DESC, f.nombreH ASC
        """
    return jsonify(_query_view_or_fallback(sql_view, sql_fallback, binds))