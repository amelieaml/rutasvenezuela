from flask import Blueprint, jsonify, request
from backend.db import OracleDatabaseError, db
from backend.validation import parse_date

bp = Blueprint("reportes_m3", __name__, url_prefix="/api/reportes-m3")


@bp.get("/rp07")
def get_rp07():
    rif_j = (request.args.get("rifJ") or "").strip()
    cod_lic = (request.args.get("codLicencia") or "").strip()
    vigencia = (request.args.get("vigencia") or "").strip().upper()

    conds = []
    binds = {}
    if rif_j:
        conds.append("ex.rifJ = :rifJ")
        binds["rifJ"] = rif_j
    if cod_lic:
        conds.append("ex.codLicencia = :codLic")
        binds["codLic"] = cod_lic
    if vigencia == "S":
        conds.append("TRUNC(SYSDATE) BETWEEN TRUNC(ex.fechaActivacion) AND TRUNC(ex.fechaVencimiento)")
    elif vigencia == "N":
        conds.append("NOT (TRUNC(SYSDATE) BETWEEN TRUNC(ex.fechaActivacion) AND TRUNC(ex.fechaVencimiento))")

    where = f"WHERE {' AND '.join(conds)}" if conds else ""
    rows = db.query(
        f"""
        SELECT ex.titulo AS "titulo",
               TO_CHAR(ex.fechaActivacion, 'YYYY-MM-DD') AS "fechaActivacion",
               TO_CHAR(ex.fechaVencimiento, 'YYYY-MM-DD') AS "fechaVencimiento",
               ex.rifJ AS "rifJ",
               c.razonSocial AS "comercio",
               ex.codLicencia || ' (' || ex.nroRegistro || ')' AS "guia",
               ex.codLicencia AS "codLicencia",
               ex.nombreR AS "ruta",
               ex.precioTotal AS "precioTotal",
               ex.descuento AS "descuento",
               ROUND(ex.precioTotal * (1 - ex.descuento / 100), 2) AS "precioFinal",
               ex.cupoMaxParticipantes AS "cupoMax",
               COUNT(ca.docIdentidad) AS "cupoUsado",
               ROUND((COUNT(ca.docIdentidad) / NULLIF(ex.cupoMaxParticipantes, 0)) * 100, 1) AS "ocupacionPct",
               ROUND(COUNT(ca.docIdentidad) * ex.precioTotal * (1 - ex.descuento / 100), 2) AS "ingresosEstimados",
               CASE WHEN TRUNC(SYSDATE) BETWEEN TRUNC(ex.fechaActivacion) AND TRUNC(ex.fechaVencimiento)
                    THEN 'Vigente' ELSE 'No vigente' END AS "estadoVigencia"
        FROM Experiencia ex
        JOIN Comercio c ON c.rifJ = ex.rifJ
        LEFT JOIN canjea ca ON ca.titulo = ex.titulo AND ca.fechaActivacion = ex.fechaActivacion
        {where}
        GROUP BY ex.titulo, ex.fechaActivacion, ex.fechaVencimiento, ex.rifJ, c.razonSocial,
                 ex.codLicencia, ex.nroRegistro, ex.nombreR, ex.precioTotal, ex.descuento, ex.cupoMaxParticipantes
        ORDER BY "ingresosEstimados" DESC, "ocupacionPct" DESC, ex.titulo
        """,
        binds,
    )
    return jsonify(rows)


@bp.get("/rp08")
def get_rp08():
    estado = (request.args.get("estado") or "").strip().lower()
    rif_j = (request.args.get("rifJ") or "").strip()
    fecha_desde = request.args.get("fechaDesde")
    fecha_hasta = request.args.get("fechaHasta")

    conds = []
    binds = {}
    if estado == "vencida":
        conds.append("LOWER(c.estado) IN ('emitida', 'emitido') AND TRUNC(c.fecha) < TRUNC(SYSDATE)")
    elif estado == "emitida":
        conds.append("LOWER(c.estado) IN ('emitida', 'emitido') AND TRUNC(c.fecha) >= TRUNC(SYSDATE)")
    elif estado:
        conds.append("LOWER(c.estado) = :estado")
        binds["estado"] = estado

    if rif_j:
        conds.append("c.rifJ = :rifJ")
        binds["rifJ"] = rif_j
    if fecha_desde:
        conds.append("TRUNC(c.fecha) >= :fechaDesde")
        binds["fechaDesde"] = parse_date(fecha_desde, "fechaDesde")
    if fecha_hasta:
        conds.append("TRUNC(c.fecha) <= :fechaHasta")
        binds["fechaHasta"] = parse_date(fecha_hasta, "fechaHasta")

    where = f"WHERE {' AND '.join(conds)}" if conds else ""
    rows = db.query(
        f"""
        SELECT c.codCredencial AS "codCredencial",
               TO_CHAR(c.fecha, 'YYYY-MM-DD') AS "fecha",
               c.hora AS "hora",
               c.monto AS "monto",
               c.cantBeneficiarios AS "cantBeneficiarios",
               c.estado AS "estado",
               CASE WHEN LOWER(c.estado) IN ('emitida', 'emitido') AND TRUNC(c.fecha) < TRUNC(SYSDATE)
                    THEN 'Vencida' ELSE c.estado END AS "estadoReporte",
               v.docIdentidad AS "docIdentidad",
               v.nombres || ' ' || v.apellidos AS "visitante",
               COALESCE(co.razonSocial, 'Guia ' || c.codLicencia) AS "validador",
               NVL(c.nombreH, 'Servicio general') AS "hito"
        FROM CredencialAcceso c
        JOIN Visitante v ON v.docIdentidad = c.docIdentidad
        LEFT JOIN Comercio co ON co.rifJ = c.rifJ
        {where}
        ORDER BY c.fecha DESC, c.codCredencial DESC
        """,
        binds,
    )
    return jsonify(rows)


@bp.get("/rp09")
def get_rp09():
    zona = (request.args.get("zona") or "").strip()
    especialidad = (request.args.get("especialidad") or "").strip()

    conds = []
    binds = {}
    if zona:
        conds.append("LOWER(g.zona) LIKE :zona")
        binds["zona"] = f"%{zona.lower()}%"
    if especialidad:
        conds.append(
            "EXISTS (SELECT 1 FROM especialidades esp WHERE esp.codLicencia = g.codLicencia "
            "AND esp.nroRegistro = g.nroRegistro AND LOWER(esp.valor) LIKE :esp)"
        )
        binds["esp"] = f"%{especialidad.lower()}%"

    where = f"WHERE {' AND '.join(conds)}" if conds else ""
    try:
        rows = db.query(
            f"""
            SELECT g.codLicencia AS "codLicencia",
                   g.nroRegistro AS "nroRegistro",
                   g.acreditacion AS "acreditacion",
                   g.zona AS "zona",
                   g.tarifa AS "tarifa",
                   g.anosTrayectoria AS "anosTrayectoria",
                   (SELECT LISTAGG(esp.valor, ', ') WITHIN GROUP (ORDER BY esp.valor)
                    FROM especialidades esp WHERE esp.codLicencia = g.codLicencia AND esp.nroRegistro = g.nroRegistro) AS "especialidades",
                   (SELECT LISTAGG(idm.valor, ', ') WITHIN GROUP (ORDER BY idm.valor)
                    FROM idiomas idm WHERE idm.codLicencia = g.codLicencia AND idm.nroRegistro = g.nroRegistro) AS "idiomas",
                   (SELECT COUNT(*) FROM Adscribe a
                    WHERE a.codLicencia = g.codLicencia AND a.nroRegistro = g.nroRegistro) AS "rutasAdscritas",
                   ROUND(NVL((
                     SELECT SUM(r.duracion)
                     FROM Adscribe a
                     JOIN Ruta r ON r.nombreR = a.nombreR AND r.nombreM = a.nombreM AND r.nombreE = a.nombreE
                     JOIN Recorrido rec ON rec.nombreR = a.nombreR AND rec.nombreM = a.nombreM AND rec.nombreE = a.nombreE
                     WHERE a.codLicencia = g.codLicencia AND a.nroRegistro = g.nroRegistro AND rec.completado = 'S'
                   ), 0) / 60, 1) AS "horasServicio",
                   (SELECT COUNT(*)
                    FROM Adscribe a
                    JOIN Evaluacion ev ON ev.nombreR = a.nombreR AND ev.nombreM = a.nombreM AND ev.nombreE = a.nombreE
                    WHERE a.codLicencia = g.codLicencia AND a.nroRegistro = g.nroRegistro) AS "totalEvaluaciones",
                   (SELECT ROUND(AVG(ev.calificacion), 2)
                    FROM Adscribe a
                    JOIN Evaluacion ev ON ev.nombreR = a.nombreR AND ev.nombreM = a.nombreM AND ev.nombreE = a.nombreE
                    WHERE a.codLicencia = g.codLicencia AND a.nroRegistro = g.nroRegistro) AS "promedioCalificacion",
                   (SELECT ROUND(AVG(ev.indiceSeguridad), 2)
                    FROM Adscribe a
                    JOIN Evaluacion ev ON ev.nombreR = a.nombreR AND ev.nombreM = a.nombreM AND ev.nombreE = a.nombreE
                    WHERE a.codLicencia = g.codLicencia AND a.nroRegistro = g.nroRegistro) AS "promedioSeguridad"
            FROM Guia g
            {where}
            ORDER BY "promedioCalificacion" DESC NULLS LAST, "horasServicio" DESC, g.anosTrayectoria DESC
            """,
            binds,
        )
    except OracleDatabaseError as err:
        if err.ora_code != "ORA-00942":
            raise
        rows = db.query(
            f"""
            SELECT g.codLicencia AS "codLicencia",
                   g.nroRegistro AS "nroRegistro",
                   g.acreditacion AS "acreditacion",
                   g.zona AS "zona",
                   g.tarifa AS "tarifa",
                   g.anosTrayectoria AS "anosTrayectoria",
                   (SELECT LISTAGG(esp.valor, ', ') WITHIN GROUP (ORDER BY esp.valor)
                    FROM especialidades esp WHERE esp.codLicencia = g.codLicencia AND esp.nroRegistro = g.nroRegistro) AS "especialidades",
                   (SELECT LISTAGG(idm.valor, ', ') WITHIN GROUP (ORDER BY idm.valor)
                    FROM idiomas idm WHERE idm.codLicencia = g.codLicencia AND idm.nroRegistro = g.nroRegistro) AS "idiomas",
                   (SELECT COUNT(*) FROM Adscribe a
                    WHERE a.codLicencia = g.codLicencia AND a.nroRegistro = g.nroRegistro) AS "rutasAdscritas",
                   ROUND(NVL((
                     SELECT SUM(r.duracion)
                     FROM Adscribe a
                     JOIN Ruta r ON r.nombreR = a.nombreR AND r.nombreM = a.nombreM AND r.nombreE = a.nombreE
                     JOIN Recorrido rec ON rec.nombreR = a.nombreR AND rec.nombreM = a.nombreM AND rec.nombreE = a.nombreE
                     WHERE a.codLicencia = g.codLicencia AND a.nroRegistro = g.nroRegistro AND rec.completado = 'S'
                   ), 0) / 60, 1) AS "horasServicio",
                   0 AS "totalEvaluaciones",
                   NULL AS "promedioCalificacion",
                   NULL AS "promedioSeguridad"
            FROM Guia g
            {where}
            ORDER BY "horasServicio" DESC, g.anosTrayectoria DESC
            """,
            binds,
        )
    return jsonify(rows)


@bp.get("/rp10")
def get_rp10():
    tipo = (request.args.get("tipo") or "").strip().lower()
    estado_ter = (request.args.get("nombreE") or "").strip()

    conds = []
    binds = {}
    if tipo == "ruta":
        conds.append("ev.nombreR IS NOT NULL")
    elif tipo == "hito":
        conds.append("ev.nombreH IS NOT NULL")
    if estado_ter:
        conds.append("(ev.nombreE = :nombreE OR ev.nombreEH = :nombreE)")
        binds["nombreE"] = estado_ter

    where = f"WHERE {' AND '.join(conds)}" if conds else ""
    rows = db.query(
        f"""
        SELECT CASE WHEN ev.nombreR IS NOT NULL THEN 'Ruta' ELSE 'Hito' END AS "tipo",
               COALESCE(ev.nombreR, ev.nombreH) AS "nombre",
               COALESCE(ev.nombreM, ev.nombreMH) AS "municipio",
               COALESCE(ev.nombreE, ev.nombreEH) AS "estado",
               COUNT(*) AS "totalEvaluaciones",
               ROUND(AVG(ev.calificacion), 2) AS "promedioCalificacion",
               ROUND(AVG(ev.indiceSeguridad), 2) AS "promedioSeguridad",
               CASE
                 WHEN AVG(ev.indiceSeguridad) >= 4 THEN 'Bajo'
                 WHEN AVG(ev.indiceSeguridad) >= 3 THEN 'Moderado'
                 ELSE 'Alto'
               END AS "nivelRiesgo",
               MAX(TO_CHAR(ev.fechaEmision, 'YYYY-MM-DD')) AS "ultimaEvaluacion"
        FROM Evaluacion ev
        {where}
        GROUP BY CASE WHEN ev.nombreR IS NOT NULL THEN 'Ruta' ELSE 'Hito' END,
                 COALESCE(ev.nombreR, ev.nombreH),
                 COALESCE(ev.nombreM, ev.nombreMH),
                 COALESCE(ev.nombreE, ev.nombreEH)
        ORDER BY "promedioSeguridad" ASC, "promedioCalificacion" ASC
        """,
        binds,
    )
    return jsonify(rows)
