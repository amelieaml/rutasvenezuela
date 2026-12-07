from flask import Blueprint, jsonify, request
from backend.authz import current_actor, log_audit
from backend.db import db
from backend.validation import InvalidPayload, parse_date, parse_float, parse_int

bp = Blueprint("experiencias", __name__, url_prefix="/api/experiencias")


def _require_str(body: dict, key: str, label: str) -> str:
    val = (body.get(key) or "").strip()
    if not val:
        raise InvalidPayload(f"El campo '{label}' es obligatorio.")
    return val


@bp.get("")
def listar_experiencias():
    solo_vigentes = request.args.get("soloVigentes") == "S"
    nombre_r = (request.args.get("nombreR") or "").strip()
    nombre_m = (request.args.get("nombreM") or "").strip()
    nombre_e = (request.args.get("nombreE") or "").strip()
    rif_j = (request.args.get("rifJ") or "").strip()
    cod_lic = (request.args.get("codLicencia") or "").strip()
    search = (request.args.get("search") or "").strip()

    conds = []
    binds = {}
    if solo_vigentes:
        conds.append("TRUNC(SYSDATE) BETWEEN TRUNC(ex.fechaActivacion) AND TRUNC(ex.fechaVencimiento)")
    if nombre_r:
        conds.append("ex.nombreR = :nombreR")
        binds["nombreR"] = nombre_r
    if nombre_m:
        conds.append("ex.nombreM = :nombreM")
        binds["nombreM"] = nombre_m
    if nombre_e:
        conds.append("ex.nombreE = :nombreE")
        binds["nombreE"] = nombre_e
    if rif_j:
        conds.append("ex.rifJ = :rifJ")
        binds["rifJ"] = rif_j
    if cod_lic:
        conds.append("ex.codLicencia = :codLic")
        binds["codLic"] = cod_lic
    if search:
        conds.append(
            "(LOWER(ex.titulo) LIKE :q OR LOWER(COALESCE(ex.descripcion, '')) LIKE :q "
            "OR LOWER(ex.codPromocional) LIKE :q OR LOWER(c.razonSocial) LIKE :q "
            "OR LOWER(ex.nombreR) LIKE :q)"
        )
        binds["q"] = f"%{search.lower()}%"

    where = f"WHERE {' AND '.join(conds)}" if conds else ""
    rows = db.query(
        f"""
        SELECT ex.titulo AS "titulo",
               TO_CHAR(ex.fechaActivacion, 'YYYY-MM-DD') AS "fechaActivacion",
               ex.descripcion AS "descripcion",
               TO_CHAR(ex.fechaVencimiento, 'YYYY-MM-DD') AS "fechaVencimiento",
               ex.precioTotal AS "precioTotal",
               ex.descuento AS "descuento",
               ROUND(ex.precioTotal * (1 - ex.descuento / 100), 2) AS "precioFinal",
               ex.cupoMaxParticipantes AS "cupoMaxParticipantes",
               COUNT(DISTINCT ca.docIdentidad) AS "cupoUsado",
               (ex.cupoMaxParticipantes - COUNT(DISTINCT ca.docIdentidad)) AS "cupoRestante",
               ex.codPromocional AS "codPromocional",
               ex.codLicencia AS "codLicencia",
               ex.nroRegistro AS "nroRegistro",
               g.zona AS "zonaGuia",
               ex.rifJ AS "rifJ",
               c.razonSocial AS "razonSocial",
               ex.nombreR AS "nombreR",
               ex.nombreM AS "nombreM",
               ex.nombreE AS "nombreE",
               CASE WHEN TRUNC(SYSDATE) BETWEEN TRUNC(ex.fechaActivacion) AND TRUNC(ex.fechaVencimiento)
                    THEN 'S' ELSE 'N' END AS "vigente",
               CASE WHEN TRUNC(ex.fechaVencimiento) < TRUNC(SYSDATE)
                    THEN 'S' ELSE 'N' END AS "vencida",
               LISTAGG(DISTINCT inc.nombreH, ', ') WITHIN GROUP (ORDER BY inc.nombreH) AS "hitosIncluidos"
        FROM Experiencia ex
        JOIN Comercio c ON c.rifJ = ex.rifJ
        JOIN Guia g ON g.codLicencia = ex.codLicencia AND g.nroRegistro = ex.nroRegistro
        LEFT JOIN canjea ca ON ca.titulo = ex.titulo AND ca.fechaActivacion = ex.fechaActivacion
        LEFT JOIN incluye inc ON inc.titulo = ex.titulo AND inc.fechaActivacion = ex.fechaActivacion
        {where}
        GROUP BY ex.titulo, ex.fechaActivacion, ex.descripcion, ex.fechaVencimiento,
                 ex.precioTotal, ex.descuento, ex.cupoMaxParticipantes, ex.codPromocional,
                 ex.codLicencia, ex.nroRegistro, g.zona, ex.rifJ, c.razonSocial,
                 ex.nombreR, ex.nombreM, ex.nombreE
        ORDER BY ex.fechaActivacion DESC, ex.titulo
        """,
        binds,
    )
    return jsonify(rows)


@bp.get("/validar-codigo")
def validar_codigo_promocional():
    codigo = (request.args.get("codigo") or "").strip()
    if not codigo:
        raise InvalidPayload("Debe indicar el código promocional a validar.")

    rows = db.query(
        """
        SELECT ex.titulo AS "titulo",
               TO_CHAR(ex.fechaActivacion, 'YYYY-MM-DD') AS "fechaActivacion",
               TO_CHAR(ex.fechaVencimiento, 'YYYY-MM-DD') AS "fechaVencimiento",
               ex.precioTotal AS "precioTotal",
               ex.descuento AS "descuento",
               ROUND(ex.precioTotal * (1 - ex.descuento / 100), 2) AS "precioFinal",
               ROUND(ex.precioTotal * (ex.descuento / 100), 2) AS "ahorro",
               ex.cupoMaxParticipantes AS "cupoMaxParticipantes",
               COUNT(DISTINCT ca.docIdentidad) AS "cupoUsado",
               (ex.cupoMaxParticipantes - COUNT(DISTINCT ca.docIdentidad)) AS "cupoRestante",
               ex.codPromocional AS "codPromocional",
               c.razonSocial AS "razonSocial",
               ex.nombreR AS "nombreR",
               CASE WHEN TRUNC(SYSDATE) BETWEEN TRUNC(ex.fechaActivacion) AND TRUNC(ex.fechaVencimiento)
                    THEN 'S' ELSE 'N' END AS "vigente"
        FROM Experiencia ex
        JOIN Comercio c ON c.rifJ = ex.rifJ
        LEFT JOIN canjea ca ON ca.titulo = ex.titulo AND ca.fechaActivacion = ex.fechaActivacion
        WHERE UPPER(ex.codPromocional) = UPPER(:codigo)
        GROUP BY ex.titulo, ex.fechaActivacion, ex.fechaVencimiento, ex.precioTotal,
                 ex.descuento, ex.cupoMaxParticipantes, ex.codPromocional, c.razonSocial, ex.nombreR
        """,
        {"codigo": codigo},
    )
    if not rows:
        return jsonify({"valido": False, "message": "Código promocional no encontrado."}), 404

    exp = rows[0]
    disponible = exp["vigente"] == "S" and int(exp["cupoRestante"]) > 0
    exp["valido"] = disponible
    exp["message"] = (
        "Código válido y vigente."
        if disponible
        else ("Experiencia fuera de vigencia." if exp["vigente"] != "S" else "Cupo agotado.")
    )
    return jsonify(exp)


@bp.post("")
def crear_experiencia():
    body = request.get_json(force=True) or {}
    titulo = _require_str(body, "titulo", "titulo")
    fecha_act = parse_date(body.get("fechaActivacion"), "fechaActivacion", required=True)
    fecha_ven = parse_date(body.get("fechaVencimiento"), "fechaVencimiento", required=True)
    if fecha_act > fecha_ven:
        raise InvalidPayload("La fecha de vencimiento debe ser posterior o igual a la fecha de activación.")

    precio = parse_float(body.get("precioTotal"), "precioTotal", required=True)
    descuento = parse_float(body.get("descuento"), "descuento", required=True)
    cupo = parse_int(body.get("cupoMaxParticipantes"), "cupoMaxParticipantes", required=True)
    if precio < 0:
        raise InvalidPayload("El precio total no puede ser negativo.")
    if not (0 <= descuento <= 100):
        raise InvalidPayload("El descuento debe estar entre 0 y 100%.")
    if cupo <= 0:
        raise InvalidPayload("El cupo máximo debe ser mayor a 0.")

    cod_promo = _require_str(body, "codPromocional", "codPromocional")
    cod_lic = _require_str(body, "codLicencia", "codLicencia")
    nro_reg = _require_str(body, "nroRegistro", "nroRegistro")
    rif_j = _require_str(body, "rifJ", "rifJ")

    actor = current_actor() or {}
    role = actor.get("role")
    if role == "Comercio":
        if rif_j != actor.get("rifJ"):
            log_audit("ACCESO_DENEGADO", "/api/experiencias", "DENEGADO", "Intento de crear experiencia para otro comercio", nivel="S")
            return jsonify({"statusCode": 403, "message": "Solo puedes crear experiencias para tu propio comercio."}), 403
    elif role == "Guia":
        if cod_lic != actor.get("codLicencia") or nro_reg != actor.get("nroRegistro"):
            log_audit("ACCESO_DENEGADO", "/api/experiencias", "DENEGADO", "Intento de crear experiencia para otro guía", nivel="S")
            return jsonify({"statusCode": 403, "message": "Solo puedes crear experiencias vinculadas a tu licencia de guía."}), 403
    nombre_r = _require_str(body, "nombreR", "nombreR")
    nombre_m = _require_str(body, "nombreM", "nombreM")
    nombre_e = _require_str(body, "nombreE", "nombreE")
    hitos = body.get("hitos") or []

    dup = db.query(
        "SELECT COUNT(*) AS N FROM Experiencia WHERE UPPER(codPromocional) = UPPER(:c)",
        {"c": cod_promo},
    )
    if dup and int(dup[0]["N"]) > 0:
        raise InvalidPayload("Ya existe otra experiencia con ese código promocional.")

    with db.transaction() as conn:
        with conn.cursor() as cur:
            cur.execute(
                """
                INSERT INTO Experiencia (
                  titulo, fechaActivacion, descripcion, fechaVencimiento,
                  precioTotal, descuento, cupoMaxParticipantes, codPromocional,
                  codLicencia, nroRegistro, rifJ, nombreR, nombreM, nombreE
                ) VALUES (
                  :titulo, :fechaActivacion, :descripcion, :fechaVencimiento,
                  :precioTotal, :descuento, :cupoMax, :codPromocional,
                  :codLicencia, :nroRegistro, :rifJ, :nombreR, :nombreM, :nombreE
                )
                """,
                {
                    "titulo": titulo,
                    "fechaActivacion": fecha_act,
                    "descripcion": (body.get("descripcion") or "").strip() or None,
                    "fechaVencimiento": fecha_ven,
                    "precioTotal": precio,
                    "descuento": descuento,
                    "cupoMax": cupo,
                    "codPromocional": cod_promo,
                    "codLicencia": cod_lic,
                    "nroRegistro": nro_reg,
                    "rifJ": rif_j,
                    "nombreR": nombre_r,
                    "nombreM": nombre_m,
                    "nombreE": nombre_e,
                },
            )
            for h in hitos:
                cur.execute(
                    """
                    INSERT INTO incluye (titulo, fechaActivacion, nombreH, nombreP, nombreMH, nombreEH)
                    VALUES (:titulo, :fechaActivacion, :nombreH, :nombreP, :nombreMH, :nombreEH)
                    """,
                    {
                        "titulo": titulo,
                        "fechaActivacion": fecha_act,
                        "nombreH": h["nombreH"],
                        "nombreP": h["nombreP"],
                        "nombreMH": h.get("nombreMH") or h.get("nombreM"),
                        "nombreEH": h.get("nombreEH") or h.get("nombreE"),
                    },
                )

    return jsonify({"message": "Experiencia promocional creada correctamente."})


@bp.put("")
def editar_experiencia():
    body = request.get_json(force=True) or {}
    titulo = _require_str(body, "titulo", "titulo")
    fecha_act = parse_date(body.get("fechaActivacion"), "fechaActivacion", required=True)
    fecha_ven = parse_date(body.get("fechaVencimiento"), "fechaVencimiento", required=True)
    if fecha_act > fecha_ven:
        raise InvalidPayload("La fecha de vencimiento debe ser posterior o igual a la fecha de activación.")

    precio = parse_float(body.get("precioTotal"), "precioTotal", required=True)
    descuento = parse_float(body.get("descuento"), "descuento", required=True)
    cupo = parse_int(body.get("cupoMaxParticipantes"), "cupoMaxParticipantes", required=True)
    if precio < 0 or not (0 <= descuento <= 100) or cupo <= 0:
        raise InvalidPayload("Precio, descuento (0-100) o cupo (>0) fuera de rango.")

    cod_promo = _require_str(body, "codPromocional", "codPromocional")
    dup = db.query(
        """
        SELECT COUNT(*) AS N FROM Experiencia
        WHERE UPPER(codPromocional) = UPPER(:c)
          AND NOT (titulo = :t AND TRUNC(fechaActivacion) = :fa)
        """,
        {"c": cod_promo, "t": titulo, "fa": fecha_act},
    )
    if dup and int(dup[0]["N"]) > 0:
        raise InvalidPayload("Ya existe otra experiencia con ese código promocional.")

    actor = current_actor() or {}
    role = actor.get("role")
    hitos = body.get("hitos") if "hitos" in body else None
    with db.transaction() as conn:
        with conn.cursor() as cur:
            cur.execute(
                "SELECT rifJ, codLicencia, nroRegistro FROM Experiencia WHERE titulo = :t AND TRUNC(fechaActivacion) = :fa",
                {"t": titulo, "fa": fecha_act},
            )
            owner = cur.fetchone()
            if not owner:
                return jsonify({"statusCode": 404, "message": "Experiencia no encontrada."}), 404
            if role == "Comercio" and owner[0] != actor.get("rifJ"):
                log_audit("ACCESO_DENEGADO", "/api/experiencias", "DENEGADO", f"Edición no autorizada sobre {titulo}", nivel="S")
                return jsonify({"statusCode": 403, "message": "Solo puedes modificar experiencias de tu propio comercio."}), 403
            if role == "Guia" and (owner[1] != actor.get("codLicencia") or owner[2] != actor.get("nroRegistro")):
                log_audit("ACCESO_DENEGADO", "/api/experiencias", "DENEGADO", f"Edición no autorizada sobre {titulo}", nivel="S")
                return jsonify({"statusCode": 403, "message": "Solo puedes modificar experiencias vinculadas a tu licencia."}), 403

            cur.execute(
                """
                UPDATE Experiencia
                   SET descripcion = :descripcion,
                       fechaVencimiento = :fechaVencimiento,
                       precioTotal = :precioTotal,
                       descuento = :descuento,
                       cupoMaxParticipantes = :cupoMax,
                       codPromocional = :codPromocional
                 WHERE titulo = :titulo AND TRUNC(fechaActivacion) = :fechaActivacion
                """,
                {
                    "titulo": titulo,
                    "fechaActivacion": fecha_act,
                    "descripcion": (body.get("descripcion") or "").strip() or None,
                    "fechaVencimiento": fecha_ven,
                    "precioTotal": precio,
                    "descuento": descuento,
                    "cupoMax": cupo,
                    "codPromocional": cod_promo,
                },
            )
            if isinstance(hitos, list):
                cur.execute(
                    "DELETE FROM incluye WHERE titulo = :titulo AND TRUNC(fechaActivacion) = :fechaActivacion",
                    {"titulo": titulo, "fechaActivacion": fecha_act},
                )
                for h in hitos:
                    cur.execute(
                        """
                        INSERT INTO incluye (titulo, fechaActivacion, nombreH, nombreP, nombreMH, nombreEH)
                        VALUES (:titulo, :fechaActivacion, :nombreH, :nombreP, :nombreMH, :nombreEH)
                        """,
                        {
                            "titulo": titulo,
                            "fechaActivacion": fecha_act,
                            "nombreH": h["nombreH"],
                            "nombreP": h["nombreP"],
                            "nombreMH": h.get("nombreMH") or h.get("nombreM"),
                            "nombreEH": h.get("nombreEH") or h.get("nombreE"),
                        },
                    )
    return jsonify({"message": "Experiencia actualizada correctamente."})


@bp.patch("/desactivar")
def desactivar_experiencia():
    actor = current_actor() or {}
    role = actor.get("role")
    body = request.get_json(force=True) or {}
    titulo = _require_str(body, "titulo", "titulo")
    fecha_act = parse_date(body.get("fechaActivacion"), "fechaActivacion", required=True)
    with db.transaction() as conn:
        with conn.cursor() as cur:
            cur.execute(
                "SELECT rifJ, codLicencia, nroRegistro FROM Experiencia WHERE titulo = :t AND TRUNC(fechaActivacion) = :fa",
                {"t": titulo, "fa": fecha_act},
            )
            owner = cur.fetchone()
            if not owner:
                return jsonify({"statusCode": 404, "message": "Experiencia no encontrada."}), 404
            if role == "Comercio" and owner[0] != actor.get("rifJ"):
                log_audit("ACCESO_DENEGADO", "/api/experiencias/desactivar", "DENEGADO", f"Desactivación ajena {titulo}", nivel="S")
                return jsonify({"statusCode": 403, "message": "Solo puedes desactivar experiencias de tu comercio."}), 403
            if role == "Guia" and (owner[1] != actor.get("codLicencia") or owner[2] != actor.get("nroRegistro")):
                log_audit("ACCESO_DENEGADO", "/api/experiencias/desactivar", "DENEGADO", f"Desactivación ajena {titulo}", nivel="S")
                return jsonify({"statusCode": 403, "message": "Solo puedes desactivar tus experiencias."}), 403
            cur.execute(
                """
                UPDATE Experiencia
                   SET fechaVencimiento = GREATEST(fechaActivacion, SYSDATE - (1/86400))
                 WHERE titulo = :titulo AND TRUNC(fechaActivacion) = :fechaActivacion
                """,
                {"titulo": titulo, "fechaActivacion": fecha_act},
            )
    return jsonify({"message": "Experiencia desactivada correctamente."})


@bp.post("/canjear")
def canjear_experiencia():
    actor = current_actor() or {}
    body = request.get_json(force=True) or {}
    doc = (
        actor.get("docIdentidadVis")
        if actor.get("role") == "Visitante"
        else _require_str(body, "docIdentidad", "docIdentidad")
    )
    titulo = _require_str(body, "titulo", "titulo")
    fecha_act = parse_date(body.get("fechaActivacion"), "fechaActivacion", required=True)

    with db.transaction() as conn:
        with conn.cursor() as cur:
            cur.execute(
                """
                SELECT ex.cupoMaxParticipantes,
                       CASE WHEN TRUNC(SYSDATE) BETWEEN TRUNC(ex.fechaActivacion) AND TRUNC(ex.fechaVencimiento)
                            THEN 1 ELSE 0 END,
                       (SELECT COUNT(*) FROM canjea ca
                        WHERE ca.titulo = ex.titulo AND ca.fechaActivacion = ex.fechaActivacion),
                       ex.fechaActivacion
                FROM Experiencia ex
                WHERE ex.titulo = :titulo AND TRUNC(ex.fechaActivacion) = :fa
                """,
                {"titulo": titulo, "fa": fecha_act},
            )
            row = cur.fetchone()
            if not row:
                return jsonify({"statusCode": 404, "message": "Experiencia no encontrada."}), 404
            cupo_max, vigente, usados, real_fa = row
            if not vigente:
                raise InvalidPayload("La experiencia no se encuentra vigente para canje.")
            if usados >= cupo_max:
                raise InvalidPayload("Se alcanzó el cupo máximo de participantes para esta experiencia.")

            cur.execute(
                """
                INSERT INTO canjea (docIdentidad, titulo, fechaActivacion)
                VALUES (:doc, :titulo, :fa)
                """,
                {"doc": doc, "titulo": titulo, "fa": real_fa},
            )

    return jsonify({"message": "Experiencia canjeada exitosamente."})


@bp.delete("/vencidas")
def retirar_vencidas():
    actor = current_actor() or {}
    role = actor.get("role")
    owner_sql = ""
    binds = {}
    if role == "Comercio":
        owner_sql = " AND ex.rifJ = :rifJ"
        binds["rifJ"] = actor.get("rifJ")
    elif role == "Guia":
        owner_sql = " AND ex.codLicencia = :lic AND ex.nroRegistro = :reg"
        binds["lic"] = actor.get("codLicencia")
        binds["reg"] = actor.get("nroRegistro")

    with db.transaction() as conn:
        with conn.cursor() as cur:
            cur.execute(
                f"""
                SELECT COUNT(*) FROM Experiencia ex
                WHERE TRUNC(ex.fechaVencimiento) < TRUNC(SYSDATE)
                  {owner_sql}
                  AND EXISTS (SELECT 1 FROM canjea ca WHERE ca.titulo = ex.titulo AND ca.fechaActivacion = ex.fechaActivacion)
                """,
                binds,
            )
            con_canjes = int(cur.fetchone()[0])

            cur.execute(
                f"""
                DELETE FROM Experiencia ex
                WHERE TRUNC(ex.fechaVencimiento) < TRUNC(SYSDATE)
                  {owner_sql}
                  AND NOT EXISTS (SELECT 1 FROM canjea ca WHERE ca.titulo = ex.titulo AND ca.fechaActivacion = ex.fechaActivacion)
                """,
                binds,
            )
            eliminadas = int(cur.rowcount or 0)

    msg = f"Se retiraron {eliminadas} experiencia(s) vencida(s)."
    if con_canjes:
        msg += f" ({con_canjes} con canjes registrados se conservaron por integridad referencial.)"
    return jsonify({"message": msg, "eliminadas": eliminadas, "conservadas": con_canjes})
