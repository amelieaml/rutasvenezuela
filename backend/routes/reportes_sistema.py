from flask import Blueprint, jsonify, request
from backend.db import db
from backend.validation import parse_date

bp = Blueprint("reportes_sistema", __name__, url_prefix="/api/reportes-sistema")


# RP-04: Incidencias por severidad, zona y tiempo de resolucion (M2)
@bp.get("/rp04")
def get_rp04():
    severidad = (request.args.get("severidad") or "").strip()
    estado = (request.args.get("estado") or "").strip()
    zona = (request.args.get("zona") or "").strip()
    f_desde = parse_date(request.args.get("fechaDesde"), "fechaDesde")
    f_hasta = parse_date(request.args.get("fechaHasta"), "fechaHasta")

    conds = []
    binds = {}
    if severidad:
        conds.append("LOWER(i.nivelSeveridad) = :severidad")
        binds["severidad"] = severidad.lower()
    if estado:
        conds.append("LOWER(i.estadoOperativo) = :estado")
        binds["estado"] = estado.lower()
    if zona:
        conds.append("LOWER(COALESCE(i.nombreEH, 'Vías / Tránsito')) = :zona")
        binds["zona"] = zona.lower()
    if f_desde is not None:
        conds.append("i.fechaDeteccion >= :fDesde")
        binds["fDesde"] = f_desde
    if f_hasta is not None:
        conds.append("i.fechaDeteccion <= :fHasta")
        binds["fHasta"] = f_hasta
    where = f"WHERE {' AND '.join(conds)}" if conds else ""

    rows = db.query(
        f"""
        SELECT i.nivelSeveridad AS "severidad",
               COALESCE(i.nombreEH, 'Vías / Tránsito') AS "zona",
               COUNT(*) AS "totalIncidencias",
               SUM(CASE WHEN i.estadoOperativo = 'preliminar' THEN 1 ELSE 0 END) AS "preliminares",
               SUM(CASE WHEN i.estadoOperativo = 'activo' THEN 1 ELSE 0 END) AS "activas",
               SUM(CASE WHEN i.estadoOperativo = 'resuelto' THEN 1 ELSE 0 END) AS "resueltas",
               ROUND(AVG(CASE WHEN i.fechaCierre IS NOT NULL THEN (i.fechaCierre - i.fechaDeteccion) END), 1) AS "promedioDiasResolucion"
        FROM Incidencia i
        {where}
        GROUP BY i.nivelSeveridad, COALESCE(i.nombreEH, 'Vías / Tránsito')
        ORDER BY "totalIncidencias" DESC, "severidad"
        """,
        binds,
    )
    return jsonify(rows)


# RP-05: Rutas mas recorridas y mejor valoradas por categoria y region (M2 + M1 + M3)
@bp.get("/rp05")
def get_rp05():
    estado = (request.args.get("estado") or request.args.get("region") or "").strip()
    categoria = (request.args.get("categoria") or "").strip()
    conds = []
    binds = {}
    if estado:
        conds.append("r.nombreE = :estado")
        binds["estado"] = estado
    if categoria:
        conds.append(
            "EXISTS (SELECT 1 FROM SeConformaPor sc JOIN Pertenece pe ON pe.nombreH = sc.nombreH AND pe.nombreP = sc.nombreP AND pe.nombreM = sc.nombreMH AND pe.nombreE = sc.nombreEH WHERE sc.nombreR = r.nombreR AND sc.nombreM = r.nombreM AND sc.nombreE = r.nombreE AND LOWER(pe.nombreC) = :cat)"
        )
        binds["cat"] = categoria.lower()
    where = f"WHERE {' AND '.join(conds)}" if conds else ""

    rows = db.query(
        f"""
        SELECT r.nombreR AS "nombreR",
               r.nombreM AS "municipio",
               r.nombreE AS "estado",
               r.nivelDificultad AS "dificultad",
               (SELECT LISTAGG(DISTINCT pe.nombreC, ', ') WITHIN GROUP (ORDER BY pe.nombreC)
                FROM SeConformaPor sc
                JOIN Pertenece pe
                  ON pe.nombreH = sc.nombreH AND pe.nombreP = sc.nombreP
                 AND pe.nombreM = sc.nombreMH AND pe.nombreE = sc.nombreEH
                WHERE sc.nombreR = r.nombreR AND sc.nombreM = r.nombreM AND sc.nombreE = r.nombreE) AS "categorias",
               (SELECT COUNT(*) FROM Recorrido rec
                WHERE rec.nombreR = r.nombreR AND rec.nombreM = r.nombreM AND rec.nombreE = r.nombreE) AS "totalRecorridos",
               (SELECT ROUND(AVG(ev.calificacion), 2) FROM Evaluacion ev
                WHERE ev.nombreR = r.nombreR AND ev.nombreM = r.nombreM AND ev.nombreE = r.nombreE) AS "calificacionPromedio",
               (SELECT COUNT(*) FROM Evaluacion ev
                WHERE ev.nombreR = r.nombreR AND ev.nombreM = r.nombreM AND ev.nombreE = r.nombreE) AS "totalEvaluaciones"
        FROM Ruta r
        {where}
        ORDER BY "totalRecorridos" DESC, "calificacionPromedio" DESC NULLS LAST, r.nombreR
        """,
        binds,
    )
    return jsonify(rows)


# RP-06: Paradas de transporte: disponibilidad, accesibilidad y equipamiento (M2)
@bp.get("/rp06")
def get_rp06():
    estado = (request.args.get("estado") or "").strip()
    municipio = (request.args.get("municipio") or "").strip()
    modalidad = (request.args.get("modalidad") or "").strip()
    accesibilidad = (request.args.get("nivelDiscapacidad") or "").strip()
    conds = []
    binds = {}
    if estado:
        conds.append("LOWER(p.estadoOperativo) = :estado")
        binds["estado"] = estado.lower()
    if modalidad:
        conds.append("LOWER(p.modalidad) = :modalidad")
        binds["modalidad"] = modalidad.lower()
    if municipio:
        conds.append(
            "(EXISTS (SELECT 1 FROM AllegadaA a WHERE a.codPT = p.codPT AND a.nombreMH = :mun)"
            " OR EXISTS (SELECT 1 FROM EsTransbordoDe t WHERE t.codPT = p.codPT AND t.nombreM = :mun))"
        )
        binds["mun"] = municipio
    if accesibilidad:
        conds.append("LOWER(p.nivelDiscapacidad) LIKE :acc")
        binds["acc"] = f"%{accesibilidad.lower()}%"
    where = f"WHERE {' AND '.join(conds)}" if conds else ""

    rows = db.query(
        f"""
        SELECT p.codPT AS "codPT",
               p.nombrePT AS "nombrePT",
               COALESCE(
                 (SELECT MIN(a.nombreMH) FROM AllegadaA a WHERE a.codPT = p.codPT),
                 (SELECT MIN(t.nombreM) FROM EsTransbordoDe t WHERE t.codPT = p.codPT),
                 'General'
               ) AS "municipio",
               p.modalidad AS "modalidad",
               p.estadoOperativo AS "estadoOperativo",
               p.nivelDiscapacidad AS "nivelDiscapacidad",
               p.tarifaBasica AS "tarifaBasica",
               p.frecuencia AS "frecuencia",
               p.capacidadAforo AS "capacidadAforo",
               (SELECT LISTAGG(e.valor, ', ') WITHIN GROUP (ORDER BY e.valor)
                FROM Equipamiento e WHERE e.codPT = p.codPT) AS "equipamiento",
               (SELECT COUNT(*) FROM Equipamiento e WHERE e.codPT = p.codPT) AS "totalEquipamiento",
               (SELECT COUNT(*) FROM EsTransbordoDe t WHERE t.codPT = p.codPT) AS "rutasTransbordo"
        FROM ParadaTransporte p
        {where}
        ORDER BY p.estadoOperativo, p.nombrePT
        """,
        binds,
    )
    return jsonify(rows)


# RP-07: Ingresos y ocupacion de experiencias por comercio y guia (M3)
@bp.get("/rp07")
def get_rp07():
    tipo = (request.args.get("tipo") or "").strip()
    mes = (request.args.get("mes") or "").strip()

    mes_cond = ""
    binds = {}
    if mes:
        mes_cond = "WHERE TO_CHAR(ex.fechaActivacion, 'YYYY-MM') = :mes"
        binds["mes"] = mes

    tipo_cond = ""
    if tipo:
        tipo_cond = "WHERE LOWER(tipo) = :tipo"
        binds["tipo"] = tipo.lower()

    rows = db.query(
        f"""
        SELECT nombre AS "nombre",
               tipo AS "tipo",
               ingresos AS "ingresoEstimado",
               ocupacion_pct AS "ocupacionPct",
               experiencias_activas AS "experienciasActivas",
               canjes_totales AS "canjes"
        FROM (
          SELECT c.razonSocial AS nombre,
                 'Comercio' AS tipo,
                 COALESCE(ROUND(SUM(cnt.canjes * (ex.precioTotal * (1 - ex.descuento / 100))), 2), 0) AS ingresos,
                 COALESCE(ROUND(AVG(cnt.canjes * 100.0 / ex.cupoMaxParticipantes), 1), 0) AS ocupacion_pct,
                 COUNT(DISTINCT ex.titulo || '|' || TO_CHAR(ex.fechaActivacion, 'YYYY-MM-DD')) AS experiencias_activas,
                 COALESCE(SUM(cnt.canjes), 0) AS canjes_totales
          FROM Experiencia ex
          JOIN Comercio c ON c.rifJ = ex.rifJ
          LEFT JOIN (
            SELECT titulo, fechaActivacion, COUNT(*) AS canjes
            FROM canjea
            GROUP BY titulo, fechaActivacion
          ) cnt ON cnt.titulo = ex.titulo AND cnt.fechaActivacion = ex.fechaActivacion
          {mes_cond}
          GROUP BY c.razonSocial
          UNION ALL
          SELECT 'Guía ' || ex.codLicencia || ' (' || ex.nroRegistro || ')' AS nombre,
                 'Guia' AS tipo,
                 COALESCE(ROUND(SUM(cnt.canjes * (ex.precioTotal * (1 - ex.descuento / 100))), 2), 0) AS ingresos,
                 COALESCE(ROUND(AVG(cnt.canjes * 100.0 / ex.cupoMaxParticipantes), 1), 0) AS ocupacion_pct,
                 COUNT(DISTINCT ex.titulo || '|' || TO_CHAR(ex.fechaActivacion, 'YYYY-MM-DD')) AS experiencias_activas,
                 COALESCE(SUM(cnt.canjes), 0) AS canjes_totales
          FROM Experiencia ex
          LEFT JOIN (
            SELECT titulo, fechaActivacion, COUNT(*) AS canjes
            FROM canjea
            GROUP BY titulo, fechaActivacion
          ) cnt ON cnt.titulo = ex.titulo AND cnt.fechaActivacion = ex.fechaActivacion
          {mes_cond}
          GROUP BY ex.codLicencia, ex.nroRegistro
        )
        {tipo_cond}
        ORDER BY ingresos DESC, ocupacion_pct DESC, nombre ASC
        """,
        binds,
    )
    return jsonify(rows)


# RP-08: Credenciales emitidas, canjeadas, canceladas y vencidas (M3)
@bp.get("/rp08")
def get_rp08():
    estado = (request.args.get("estado") or "").strip()
    mes = (request.args.get("mes") or "").strip()

    conds = []
    binds = {}
    if estado:
        conds.append("estado = :estado")
        binds["estado"] = estado
    if mes:
        conds.append("TO_CHAR(TRUNC(fecha, 'MM'), 'YYYY-MM') = :mes")
        binds["mes"] = mes
    where = f"WHERE {' AND '.join(conds)}" if conds else ""

    resumen = db.query(
        f"""
        SELECT estado AS "estado",
               COUNT(*) AS "cantidad",
               COALESCE(SUM(monto), 0) AS "montoTotal",
               COALESCE(SUM(cantBeneficiarios), 0) AS "beneficiarios"
        FROM CredencialAcceso
        {where}
        GROUP BY estado
        ORDER BY "cantidad" DESC
        """,
        binds,
    )
    por_mes = db.query(
        f"""
        SELECT TO_CHAR(TRUNC(fecha, 'MM'), 'YYYY-MM') AS "mes",
               SUM(CASE WHEN estado = 'emitido' THEN 1 ELSE 0 END) AS "emitidas",
               SUM(CASE WHEN estado = 'canjeado' THEN 1 ELSE 0 END) AS "canjeadas",
               SUM(CASE WHEN estado = 'cancelado' THEN 1 ELSE 0 END) AS "canceladas",
               SUM(CASE WHEN estado = 'vencido' THEN 1 ELSE 0 END) AS "vencidas",
               COUNT(*) AS "total",
               COALESCE(SUM(monto), 0) AS "montoTotal"
        FROM CredencialAcceso
        {where}
        GROUP BY TO_CHAR(TRUNC(fecha, 'MM'), 'YYYY-MM')
        ORDER BY "mes" DESC
        """,
        binds,
    )
    return jsonify({"resumen": resumen, "porMes": por_mes})


# RP-09: Ranking de guias por evaluaciones, horas de servicio y especialidad (M3 + M2)
@bp.get("/rp09")
def get_rp09():
    especialidad = (request.args.get("especialidad") or "").strip()
    conds = []
    binds = {}
    if especialidad:
        conds.append("esp.coincide = 1")
        binds["esp"] = f"%{especialidad.lower()}%"
    where = f"WHERE {' AND '.join(conds)}" if conds else ""

    # Si no hay filtro, no se usa el bind :esp en el SQL; se usa un LIKE inofensivo
    like_expr = "LOWER(e.valor) LIKE :esp" if especialidad else "1 = 0"

    rows = db.query(
        f"""
        WITH esp AS (
            SELECT e.codLicencia,
                   e.nroRegistro,
                   LISTAGG(e.valor, ', ') WITHIN GROUP (ORDER BY e.valor) AS especialidad,
                   MAX(CASE WHEN {like_expr} THEN 1 ELSE 0 END) AS coincide
            FROM especialidades e
            GROUP BY e.codLicencia, e.nroRegistro
        ),
        eva AS (
            SELECT ad.codLicencia,
                   ad.nroRegistro,
                   ROUND(AVG(ev.calificacion), 2) AS evaluacion_prom
            FROM Adscribe ad
            JOIN Evaluacion ev ON ev.nombreR = ad.nombreR
                              AND ev.nombreM = ad.nombreM
                              AND ev.nombreE = ad.nombreE
            GROUP BY ad.codLicencia, ad.nroRegistro
        ),
        hrs AS (
            SELECT ad.codLicencia,
                   ad.nroRegistro,
                   ROUND(SUM(r.duracion) / 60, 2) AS horas_servicio
            FROM Adscribe ad
            JOIN Recorrido rc ON rc.nombreR = ad.nombreR
                             AND rc.nombreM = ad.nombreM
                             AND rc.nombreE = ad.nombreE
            JOIN Ruta r ON r.nombreR = rc.nombreR
                       AND r.nombreM = rc.nombreM
                       AND r.nombreE = rc.nombreE
            WHERE rc.completado = 'S'
            GROUP BY ad.codLicencia, ad.nroRegistro
        ),
        ads AS (
            SELECT ad.codLicencia,
                   ad.nroRegistro,
                   COUNT(*) AS rutas_adscritas
            FROM Adscribe ad
            GROUP BY ad.codLicencia, ad.nroRegistro
        ),
        cred AS (
            SELECT cr.codLicencia,
                   cr.nroRegistro,
                   COUNT(*) AS credenciales
            FROM CredencialAcceso cr
            GROUP BY cr.codLicencia, cr.nroRegistro
        )
        SELECT g.codLicencia || ' (' || g.nroRegistro || ')' AS "codLicencia",
               g.nroRegistro                                 AS "nroRegistro",
               g.zona                                        AS "zona",
               g.tarifa                                      AS "tarifa",
               g.anosTrayectoria                             AS "anosTrayectoria",
               COALESCE(esp.especialidad, 'General')         AS "especialidades",
               COALESCE(cred.credenciales, 0)                AS "credencialesValidadas",
               COALESCE(hrs.horas_servicio, 0)               AS "horasServicio",
               COALESCE(ads.rutas_adscritas, 0)              AS "rutasAdscritas",
               COALESCE(eva.evaluacion_prom, 0)              AS "calificacionPromedio"
        FROM Guia g
        LEFT JOIN esp  ON esp.codLicencia  = g.codLicencia AND esp.nroRegistro  = g.nroRegistro
        LEFT JOIN eva  ON eva.codLicencia  = g.codLicencia AND eva.nroRegistro  = g.nroRegistro
        LEFT JOIN hrs  ON hrs.codLicencia  = g.codLicencia AND hrs.nroRegistro  = g.nroRegistro
        LEFT JOIN ads  ON ads.codLicencia  = g.codLicencia AND ads.nroRegistro  = g.nroRegistro
        LEFT JOIN cred ON cred.codLicencia = g.codLicencia AND cred.nroRegistro = g.nroRegistro
        {where}
        ORDER BY "calificacionPromedio" DESC, "horasServicio" DESC, g.anosTrayectoria DESC
        """,
        binds,
    )
    return jsonify(rows)

# RP-10: Satisfaccion y seguridad percibida por ruta y hito (M3)
@bp.get("/rp10")
def get_rp10():
    tipo = (request.args.get("tipo") or "").strip()
    ruta = (request.args.get("ruta") or "").strip()
    hito = (request.args.get("hito") or "").strip()
    conds = []
    binds = {}
    if tipo == "Ruta":
        conds.append("e.nombreR IS NOT NULL")
    elif tipo == "Hito":
        conds.append("e.nombreH IS NOT NULL")
    if ruta:
        conds.append("e.nombreR = :ruta")
        binds["ruta"] = ruta
    if hito:
        conds.append("e.nombreH = :hito")
        binds["hito"] = hito
    where = f"WHERE {' AND '.join(conds)}" if conds else ""

    rows = db.query(
        f"""
        SELECT CASE WHEN e.nombreR IS NOT NULL THEN 'Ruta' ELSE 'Hito' END AS "tipo",
               COALESCE(e.nombreR, e.nombreH) AS "nombre",
               COALESCE(e.nombreE, e.nombreEH) AS "estado",
               COUNT(*) AS "totalEvaluaciones",
               ROUND(AVG(e.calificacion), 2) AS "satisfaccionPromedio",
               ROUND(AVG(e.indiceSeguridad), 2) AS "seguridadPromedio"
        FROM Evaluacion e
        {where}
        GROUP BY CASE WHEN e.nombreR IS NOT NULL THEN 'Ruta' ELSE 'Hito' END,
                 COALESCE(e.nombreR, e.nombreH),
                 COALESCE(e.nombreE, e.nombreEH)
        ORDER BY "seguridadPromedio" ASC, "satisfaccionPromedio" DESC
        """,
        binds,
    )
    return jsonify(rows)
