from flask import Blueprint, jsonify, request
from backend.db import db
from backend.validation import parse_date

bp = Blueprint("reportes_m1", __name__, url_prefix="/api/reportes-m1")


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

    rows = db.query(
        f"""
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
        """,
        binds,
    )
    return jsonify(rows)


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

    rows = db.query(
        f"""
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
        """,
        binds,
    )
    return jsonify(rows)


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
        conds.append("LOWER(NVL(categorias, '')) LIKE :cat")
        binds["cat"] = f"%{categoria.lower()}%"
    where = f"WHERE {' AND '.join(conds)}" if conds else ""

    rows = db.query(
        f"""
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
        """,
        binds,
    )
    return jsonify(rows)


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

    rows = db.query(
        f"""
        SELECT f.nombreH AS "nombreH",
               f.nombreP AS "nombreP",
               f.nombreM AS "nombreM",
               f.nombreE AS "nombreE",
               f.estadoOperativo AS "estadoOperativo",
               f.latitud AS "latitud",
               f.longitud AS "longitud",
               f.elevacion AS "elevacion",
               f.categorias AS "categorias",
               NVL(a.total_visitas, 0) AS "totalVisitas",
               NVL(c.incidencias_activas, 0) AS "incidenciasActivas"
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
        """,
        binds,
    )
    return jsonify(rows)