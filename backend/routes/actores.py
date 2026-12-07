from flask import Blueprint, jsonify, request
import oracledb
from backend.authz import current_actor, log_audit
from backend.db import OracleDatabaseError, db
from backend.security import hash_password, verify_password
from backend.validation import (
    InvalidPayload,
    parse_float,
    parse_int,
    validate_cod_licencia,
    validate_doc_identidad,
    validate_nro_registro,
    validate_rif_comercio,
    validate_rif_institucion,
)

bp = Blueprint("actores", __name__, url_prefix="/api/actores")


def _is_owner_or_inst(actor: dict | None, target_user_id) -> bool:
    if not actor or not actor.get("idUsuario"):
        return False
    if actor.get("role") == "Institucion":
        return True
    try:
        return int(actor["idUsuario"]) == int(target_user_id)
    except Exception:
        return False


def _mask_visitante_row(row: dict, actor: dict | None) -> dict:
    out = dict(row)
    if not _is_owner_or_inst(actor, out.get("idUsuario")):
        out["tlfEmergencia"] = "***PROTEGIDO***" if out.get("tlfEmergencia") else None
        out["gSanguineo"] = "***" if out.get("gSanguineo") else None
        out["datosSensiblesProtegidos"] = True
    return out


def _mask_comercio_row(row: dict, actor: dict | None) -> dict:
    out = dict(row)
    if not _is_owner_or_inst(actor, out.get("idUsuario")):
        cta = str(out.get("cuentaBancariaI") or "")
        out["cuentaBancariaI"] = f"****{cta[-4:]}" if len(cta) >= 4 else "****"
        out["nroPSanitario"] = "***RESTRINGIDO***" if out.get("nroPSanitario") else None
        out["datosSensiblesProtegidos"] = True
    return out


def _deny_owner(recurso: str, message: str):
    log_audit("ACCESO_DENEGADO", recurso, "DENEGADO", message, nivel="S")
    return jsonify({"statusCode": 403, "message": message}), 403

VALID_BLOOD_TYPES = {"A+", "A-", "B+", "B-", "AB+", "AB-", "O+", "O-"}


def _split_tags(raw) -> list[str]:
    if isinstance(raw, list):
        items = [str(x).strip() for x in raw]
    elif isinstance(raw, str):
        items = [x.strip() for x in raw.split(",")]
    else:
        items = []
    seen = set()
    out = []
    for item in items:
        if item and item.lower() not in seen:
            seen.add(item.lower())
            out.append(item)
    return out


def _require_str(body: dict, key: str, label: str) -> str:
    val = (body.get(key) or "").strip()
    if not val:
        raise InvalidPayload(f"El campo '{label}' es obligatorio.")
    return val


@bp.get("")
def listar_todos_actores():
    search = (request.args.get("search") or "").strip().lower()
    tipo = (request.args.get("tipo") or "").strip().lower()

    visitantes = []
    guias = []
    comercios = []
    instituciones = []

    if not tipo or tipo == "visitante":
        cond = ""
        binds = {}
        if search:
            cond = (
                "WHERE LOWER(v.docIdentidad) LIKE :q "
                "OR LOWER(v.nombres || ' ' || v.apellidos) LIKE :q "
                "OR LOWER(COALESCE(v.paisOrigen, '')) LIKE :q"
            )
            binds["q"] = f"%{search}%"
        visitantes = db.query(
            f"""
            SELECT v.docIdentidad AS "docIdentidad",
                   v.nombres AS "nombres",
                   v.apellidos AS "apellidos",
                   v.idUsuario AS "idUsuario",
                   v.tlfEmergencia AS "tlfEmergencia",
                   v.gSanguineo AS "gSanguineo",
                   v.paisOrigen AS "paisOrigen",
                   v.idiomaNativo AS "idiomaNativo",
                   (SELECT LISTAGG(ea.valor, ', ') WITHIN GROUP (ORDER BY ea.valor)
                    FROM eAccesibilidad ea WHERE ea.docIdentidad = v.docIdentidad) AS "accesibilidad"
            FROM Visitante v
            {cond}
            ORDER BY v.nombres, v.apellidos
            """,
            binds,
        )

    if not tipo or tipo == "guia":
        cond = ""
        binds = {}
        if search:
            cond = (
                "WHERE LOWER(g.codLicencia) LIKE :q "
                "OR LOWER(g.nroRegistro) LIKE :q "
                "OR LOWER(g.zona) LIKE :q "
                "OR LOWER(g.acreditacion) LIKE :q"
            )
            binds["q"] = f"%{search}%"
        guias = db.query(
            f"""
            SELECT g.codLicencia AS "codLicencia",
                   g.nroRegistro AS "nroRegistro",
                   g.acreditacion AS "acreditacion",
                   g.anosTrayectoria AS "anosTrayectoria",
                   g.tarifa AS "tarifa",
                   g.zona AS "zona",
                   g.idUsuario AS "idUsuario",
                   (SELECT LISTAGG(e.valor, ', ') WITHIN GROUP (ORDER BY e.valor)
                    FROM especialidades e
                    WHERE e.codLicencia = g.codLicencia AND e.nroRegistro = g.nroRegistro) AS "especialidades",
                   (SELECT LISTAGG(i.valor, ', ') WITHIN GROUP (ORDER BY i.valor)
                    FROM idiomas i
                    WHERE i.codLicencia = g.codLicencia AND i.nroRegistro = g.nroRegistro) AS "idiomas"
            FROM Guia g
            {cond}
            ORDER BY g.codLicencia, g.nroRegistro
            """,
            binds,
        )

    if not tipo or tipo == "comercio":
        cond = ""
        binds = {}
        if search:
            cond = (
                "WHERE LOWER(c.rifJ) LIKE :q "
                "OR LOWER(c.razonSocial) LIKE :q "
                "OR LOWER(c.categoria) LIKE :q"
            )
            binds["q"] = f"%{search}%"
        comercios = db.query(
            f"""
            SELECT c.rifJ AS "rifJ",
                   c.razonSocial AS "razonSocial",
                   c.categoria AS "categoria",
                   c.horario AS "horario",
                   c.aforo AS "aforo",
                   c.nroPSanitario AS "nroPSanitario",
                   c.cuentaBancariaI AS "cuentaBancariaI",
                   c.idUsuario AS "idUsuario"
            FROM Comercio c
            {cond}
            ORDER BY c.razonSocial
            """,
            binds,
        )

    if not tipo or tipo == "institucion":
        cond = ""
        binds = {}
        if search:
            cond = (
                "WHERE LOWER(i.rifI) LIKE :q "
                "OR LOWER(i.denomOf) LIKE :q "
                "OR LOWER(i.nivelTerritorial) LIKE :q"
            )
            binds["q"] = f"%{search}%"
        instituciones = db.query(
            f"""
            SELECT i.rifI AS "rifI",
                   i.denomOf AS "denomOf",
                   i.nivelTerritorial AS "nivelTerritorial",
                   i.decretoAP AS "decretoAP",
                   i.nomFuncionario AS "nomFuncionario",
                   i.idUsuario AS "idUsuario"
            FROM Institucion i
            {cond}
            ORDER BY i.denomOf
            """,
            binds,
        )

    actor = current_actor()
    return jsonify(
        {
            "visitantes": [_mask_visitante_row(v, actor) for v in visitantes],
            "guias": guias,
            "comercios": [_mask_comercio_row(c, actor) for c in comercios],
            "instituciones": instituciones,
        }
    )


# ==================== VISITANTES (RF-25, RF-33, RF-36) ====================


@bp.get("/visitantes/<doc_identidad>")
def perfil_visitante(doc_identidad: str):
    rows = db.query(
        """
        SELECT v.docIdentidad AS "docIdentidad",
               v.nombres AS "nombres",
               v.apellidos AS "apellidos",
               v.idUsuario AS "idUsuario",
               v.tlfEmergencia AS "tlfEmergencia",
               v.gSanguineo AS "gSanguineo",
               v.paisOrigen AS "paisOrigen",
               v.idiomaNativo AS "idiomaNativo",
               (SELECT LISTAGG(ea.valor, ', ') WITHIN GROUP (ORDER BY ea.valor)
                FROM eAccesibilidad ea WHERE ea.docIdentidad = v.docIdentidad) AS "accesibilidad"
        FROM Visitante v
        WHERE v.docIdentidad = :doc
        """,
        {"doc": doc_identidad},
    )
    if not rows:
        return jsonify({"statusCode": 404, "message": "Visitante no encontrado."}), 404

    try:
        historial = db.query(
            """
            SELECT 'Recorrido' AS "tipo",
                   TO_CHAR(fechaInicio, 'YYYY-MM-DD') AS "fecha",
                   nombreR || ' (' || CASE WHEN completado = 'S' THEN 'Completado' ELSE 'En curso' END || ')' AS "detalle"
            FROM Recorrido
            WHERE docIdentidadVis = :doc
            UNION ALL
            SELECT 'Credencial' AS "tipo",
                   TO_CHAR(fecha, 'YYYY-MM-DD') AS "fecha",
                   codCredencial || ' · ' || estado || ' (Bs. ' || TO_CHAR(monto, 'FM999990.00') || ')' AS "detalle"
            FROM CredencialAcceso
            WHERE docIdentidad = :doc
            UNION ALL
            SELECT 'Canje experiencia' AS "tipo",
                   TO_CHAR(fechaActivacion, 'YYYY-MM-DD') AS "fecha",
                   titulo AS "detalle"
            FROM canjea
            WHERE docIdentidad = :doc
            UNION ALL
            SELECT 'Evaluacion' AS "tipo",
                   TO_CHAR(fechaEmision, 'YYYY-MM-DD') AS "fecha",
                   'Resena #' || codResena || ' · ' || COALESCE(nombreR, nombreH, 'General') || ' (' || calificacion || '/5)' AS "detalle"
            FROM Evaluacion
            WHERE docIdentidad = :doc
            ORDER BY 2 DESC NULLS LAST
            """,
            {"doc": doc_identidad},
        )
    except OracleDatabaseError as err:
        if err.ora_code != "ORA-00942":
            raise
        historial = db.query(
            """
            SELECT 'Recorrido' AS "tipo",
                   TO_CHAR(fechaInicio, 'YYYY-MM-DD') AS "fecha",
                   nombreR || ' (' || CASE WHEN completado = 'S' THEN 'Completado' ELSE 'En curso' END || ')' AS "detalle"
            FROM Recorrido
            WHERE docIdentidadVis = :doc
            ORDER BY 2 DESC NULLS LAST
            """,
            {"doc": doc_identidad},
        )

    try:
        stats_rows = db.query(
            """
            SELECT (SELECT COUNT(*) FROM Recorrido WHERE docIdentidadVis = :doc AND completado = 'S') AS "rutasCompletadas",
                   (SELECT COUNT(*) FROM Evaluacion WHERE docIdentidad = :doc) AS "evaluacionesHechas",
                   (SELECT COUNT(*) FROM canjea WHERE docIdentidad = :doc) AS "experienciasCanjeadas",
                   (SELECT COUNT(*) FROM CredencialAcceso WHERE docIdentidad = :doc AND LOWER(estado) IN ('canjeada', 'canjeado')) AS "credencialesCanjeadas"
            FROM DUAL
            """,
            {"doc": doc_identidad},
        )
    except OracleDatabaseError as err:
        if err.ora_code != "ORA-00942":
            raise
        stats_rows = db.query(
            """
            SELECT (SELECT COUNT(*) FROM Recorrido WHERE docIdentidadVis = :doc AND completado = 'S') AS "rutasCompletadas",
                   0 AS "evaluacionesHechas",
                   0 AS "experienciasCanjeadas",
                   0 AS "credencialesCanjeadas"
            FROM DUAL
            """,
            {"doc": doc_identidad},
        )
    stats = stats_rows[0] if stats_rows else {}
    insignias = _build_visitor_badges(stats)

    actor = current_actor()
    perfil_masked = _mask_visitante_row(rows[0], actor)
    is_owner = _is_owner_or_inst(actor, rows[0].get("idUsuario"))
    return jsonify(
        {
            "perfil": perfil_masked,
            "historial": historial if is_owner else [],
            "estadisticas": stats,
            "insignias": insignias,
        }
    )


def _build_visitor_badges(stats: dict) -> list[dict]:
    rutas = int(stats.get("rutasCompletadas") or 0)
    evals = int(stats.get("evaluacionesHechas") or 0)
    canjes = int(stats.get("experienciasCanjeadas") or 0)
    creds = int(stats.get("credencialesCanjeadas") or 0)
    badges = []
    if rutas >= 1:
        badges.append({"codigo": "RUTA_VERIFICADA", "nombre": "Explorador Verificado", "nivel": "Bronce" if rutas < 3 else "Oro", "motivo": f"{rutas} ruta(s) completada(s)"})
    if rutas >= 3:
        badges.append({"codigo": "TROTERRUTAS", "nombre": "Maestro de Rutas", "nivel": "Oro", "motivo": "3 o más circuitos completados"})
    if evals >= 1:
        badges.append({"codigo": "VOZ_VIAJERA", "nombre": "Voz Confiable", "nivel": "Plata" if evals < 3 else "Oro", "motivo": f"{evals} evaluación(es) verificada(s)"})
    if canjes >= 1 or creds >= 1:
        badges.append({"codigo": "ALIADO_CULTURAL", "nombre": "Impulsor Local", "nivel": "Plata", "motivo": f"{canjes + creds} experiencia(s) y credencial(es) canjeada(s)"})
    return badges


def create_visitante_actor(body: dict) -> dict:
    doc = validate_doc_identidad(_require_str(body, "docIdentidad", "docIdentidad"))
    nombres = _require_str(body, "nombres", "nombres")
    apellidos = _require_str(body, "apellidos", "apellidos")
    contrasena = _require_str(body, "contrasena", "contrasena")
    g_sang = (body.get("gSanguineo") or "").strip().upper() or None
    if g_sang and g_sang not in VALID_BLOOD_TYPES:
        raise InvalidPayload("Grupo sanguíneo inválido. Valores válidos: A+, A-, B+, B-, AB+, AB-, O+, O-.")

    accesibilidad = _split_tags(body.get("accesibilidad"))
    hashed_pw = hash_password(contrasena)

    with db.transaction() as conn:
        with conn.cursor() as cur:
            id_out = cur.var(oracledb.NUMBER)
            cur.execute(
                "INSERT INTO Usuario (contrasena) VALUES (:contrasena) RETURNING id INTO :idOut",
                {"contrasena": hashed_pw, "idOut": id_out},
            )
            id_usuario = int(id_out.getvalue()[0] if isinstance(id_out.getvalue(), list) else id_out.getvalue())

            cur.execute(
                """
                INSERT INTO Visitante (
                  docIdentidad, nombres, apellidos, idUsuario,
                  tlfEmergencia, gSanguineo, paisOrigen, idiomaNativo
                ) VALUES (
                  :docIdentidad, :nombres, :apellidos, :idUsuario,
                  :tlfEmergencia, :gSanguineo, :paisOrigen, :idiomaNativo
                )
                """,
                {
                    "docIdentidad": doc,
                    "nombres": nombres,
                    "apellidos": apellidos,
                    "idUsuario": id_usuario,
                    "tlfEmergencia": (body.get("tlfEmergencia") or "").strip() or None,
                    "gSanguineo": g_sang,
                    "paisOrigen": (body.get("paisOrigen") or "").strip() or None,
                    "idiomaNativo": (body.get("idiomaNativo") or "").strip() or None,
                },
            )
            for tag in accesibilidad:
                cur.execute(
                    "INSERT INTO eAccesibilidad (docIdentidad, valor) VALUES (:doc, :val)",
                    {"doc": doc, "val": tag},
                )

    return {
        "message": "Visitante y cuenta de acceso registrados correctamente.",
        "idUsuario": id_usuario,
        "docIdentidad": doc,
        "actor": {
            "key": f"vis-{id_usuario}",
            "role": "Visitante",
            "label": f"{nombres} {apellidos} · Visitante",
            "idUsuario": id_usuario,
            "docIdentidadVis": doc,
        },
    }


@bp.post("/visitantes")
def registrar_visitante():
    body = request.get_json(force=True) or {}
    res = create_visitante_actor(body)
    return jsonify({"message": res["message"], "idUsuario": res["idUsuario"], "docIdentidad": res["docIdentidad"]})


@bp.put("/visitantes/<doc_identidad>")
def actualizar_visitante(doc_identidad: str):
    actor = current_actor() or {}
    if actor.get("role") != "Institucion":
        if actor.get("role") != "Visitante" or actor.get("docIdentidadVis") != doc_identidad:
            return _deny_owner(f"/api/actores/visitantes/{doc_identidad}", "Solo puedes modificar tu propio perfil de visitante.")
    body = request.get_json(force=True) or {}
    nombres = _require_str(body, "nombres", "nombres")
    apellidos = _require_str(body, "apellidos", "apellidos")
    g_sang = (body.get("gSanguineo") or "").strip().upper() or None
    if g_sang and g_sang not in VALID_BLOOD_TYPES:
        raise InvalidPayload("Grupo sanguíneo inválido.")

    accesibilidad = _split_tags(body.get("accesibilidad")) if "accesibilidad" in body else None

    with db.transaction() as conn:
        with conn.cursor() as cur:
            cur.execute(
                """
                UPDATE Visitante
                   SET nombres = :nombres,
                       apellidos = :apellidos,
                       tlfEmergencia = :tlfEmergencia,
                       gSanguineo = :gSanguineo,
                       paisOrigen = :paisOrigen,
                       idiomaNativo = :idiomaNativo
                 WHERE docIdentidad = :docIdentidad
                """,
                {
                    "docIdentidad": doc_identidad,
                    "nombres": nombres,
                    "apellidos": apellidos,
                    "tlfEmergencia": (body.get("tlfEmergencia") or "").strip() or None,
                    "gSanguineo": g_sang,
                    "paisOrigen": (body.get("paisOrigen") or "").strip() or None,
                    "idiomaNativo": (body.get("idiomaNativo") or "").strip() or None,
                },
            )
            if cur.rowcount == 0:
                return jsonify({"statusCode": 404, "message": "Visitante no encontrado."}), 404
            if accesibilidad is not None:
                cur.execute("DELETE FROM eAccesibilidad WHERE docIdentidad = :doc", {"doc": doc_identidad})
                for tag in accesibilidad:
                    cur.execute(
                        "INSERT INTO eAccesibilidad (docIdentidad, valor) VALUES (:doc, :val)",
                        {"doc": doc_identidad, "val": tag},
                    )
    return jsonify({"message": "Datos del visitante actualizados correctamente."})


# ==================== GUIAS (RF-26, RF-33, RF-36, RF-45) ====================


@bp.get("/guias")
def buscar_guias():
    zona = (request.args.get("zona") or "").strip()
    idioma = (request.args.get("idioma") or "").strip()
    especialidad = (request.args.get("especialidad") or "").strip()
    search = (request.args.get("search") or "").strip()
    tarifa_max = parse_float(request.args.get("tarifaMax"), "tarifaMax")

    conds = []
    binds = {}
    if zona:
        conds.append("LOWER(g.zona) LIKE :zona")
        binds["zona"] = f"%{zona.lower()}%"
    if tarifa_max is not None:
        conds.append("g.tarifa <= :tarifaMax")
        binds["tarifaMax"] = tarifa_max
    if idioma:
        conds.append(
            "EXISTS (SELECT 1 FROM idiomas i WHERE i.codLicencia = g.codLicencia "
            "AND i.nroRegistro = g.nroRegistro AND LOWER(i.valor) LIKE :idioma)"
        )
        binds["idioma"] = f"%{idioma.lower()}%"
    if especialidad:
        conds.append(
            "EXISTS (SELECT 1 FROM especialidades e WHERE e.codLicencia = g.codLicencia "
            "AND e.nroRegistro = g.nroRegistro AND LOWER(e.valor) LIKE :esp)"
        )
        binds["esp"] = f"%{especialidad.lower()}%"
    if search:
        conds.append(
            "(LOWER(g.codLicencia) LIKE :q OR LOWER(g.nroRegistro) LIKE :q "
            "OR LOWER(g.acreditacion) LIKE :q OR LOWER(g.zona) LIKE :q)"
        )
        binds["q"] = f"%{search.lower()}%"

    where = f"WHERE {' AND '.join(conds)}" if conds else ""
    try:
        rows = db.query(
            f"""
            SELECT g.codLicencia AS "codLicencia",
                   g.nroRegistro AS "nroRegistro",
                   g.acreditacion AS "acreditacion",
                   g.anosTrayectoria AS "anosTrayectoria",
                   g.tarifa AS "tarifa",
                   g.zona AS "zona",
                   g.idUsuario AS "idUsuario",
                   (SELECT LISTAGG(e.valor, ', ') WITHIN GROUP (ORDER BY e.valor)
                    FROM especialidades e
                    WHERE e.codLicencia = g.codLicencia AND e.nroRegistro = g.nroRegistro) AS "especialidades",
                   (SELECT LISTAGG(i.valor, ', ') WITHIN GROUP (ORDER BY i.valor)
                    FROM idiomas i
                    WHERE i.codLicencia = g.codLicencia AND i.nroRegistro = g.nroRegistro) AS "idiomas",
                   (SELECT COUNT(*) FROM Adscribe a
                    WHERE a.codLicencia = g.codLicencia AND a.nroRegistro = g.nroRegistro) AS "rutasAdscritas",
                   (SELECT COUNT(*) FROM Experiencia ex
                    WHERE ex.codLicencia = g.codLicencia AND ex.nroRegistro = g.nroRegistro) AS "totalExperiencias",
                   (SELECT ROUND(AVG(ev.calificacion), 2)
                    FROM Adscribe a
                    JOIN Evaluacion ev ON ev.nombreR = a.nombreR AND ev.nombreM = a.nombreM AND ev.nombreE = a.nombreE
                    WHERE a.codLicencia = g.codLicencia AND a.nroRegistro = g.nroRegistro) AS "promedioCalificacion",
                   (SELECT COUNT(*)
                    FROM Adscribe a
                    JOIN Evaluacion ev ON ev.nombreR = a.nombreR AND ev.nombreM = a.nombreM AND ev.nombreE = a.nombreE
                    WHERE a.codLicencia = g.codLicencia AND a.nroRegistro = g.nroRegistro) AS "totalEvaluaciones"
            FROM Guia g
            {where}
            ORDER BY "promedioCalificacion" DESC NULLS LAST, g.anosTrayectoria DESC, g.tarifa ASC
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
                   g.anosTrayectoria AS "anosTrayectoria",
                   g.tarifa AS "tarifa",
                   g.zona AS "zona",
                   g.idUsuario AS "idUsuario",
                   (SELECT LISTAGG(e.valor, ', ') WITHIN GROUP (ORDER BY e.valor)
                    FROM especialidades e
                    WHERE e.codLicencia = g.codLicencia AND e.nroRegistro = g.nroRegistro) AS "especialidades",
                   (SELECT LISTAGG(i.valor, ', ') WITHIN GROUP (ORDER BY i.valor)
                    FROM idiomas i
                    WHERE i.codLicencia = g.codLicencia AND i.nroRegistro = g.nroRegistro) AS "idiomas",
                   (SELECT COUNT(*) FROM Adscribe a
                    WHERE a.codLicencia = g.codLicencia AND a.nroRegistro = g.nroRegistro) AS "rutasAdscritas",
                   0 AS "totalExperiencias",
                   NULL AS "promedioCalificacion",
                   0 AS "totalEvaluaciones"
            FROM Guia g
            {where}
            ORDER BY g.anosTrayectoria DESC, g.tarifa ASC
            """,
            binds,
        )
    return jsonify(rows)


@bp.get("/guias/<cod_licencia>/<nro_registro>")
def perfil_guia(cod_licencia: str, nro_registro: str):
    rows = db.query(
        """
        SELECT g.codLicencia AS "codLicencia",
               g.nroRegistro AS "nroRegistro",
               g.acreditacion AS "acreditacion",
               g.anosTrayectoria AS "anosTrayectoria",
               g.tarifa AS "tarifa",
               g.zona AS "zona",
               g.idUsuario AS "idUsuario",
               (SELECT LISTAGG(e.valor, ', ') WITHIN GROUP (ORDER BY e.valor)
                FROM especialidades e
                WHERE e.codLicencia = g.codLicencia AND e.nroRegistro = g.nroRegistro) AS "especialidades",
               (SELECT LISTAGG(i.valor, ', ') WITHIN GROUP (ORDER BY i.valor)
                FROM idiomas i
                WHERE i.codLicencia = g.codLicencia AND i.nroRegistro = g.nroRegistro) AS "idiomas"
        FROM Guia g
        WHERE g.codLicencia = :lic AND g.nroRegistro = :reg
        """,
        {"lic": cod_licencia, "reg": nro_registro},
    )
    if not rows:
        return jsonify({"statusCode": 404, "message": "Guía no encontrado."}), 404

    rutas = db.query(
        """
        SELECT r.nombreR AS "nombreR",
               r.nombreM AS "nombreM",
               r.nombreE AS "nombreE",
               r.duracion AS "duracion",
               r.nivelDificultad AS "nivelDificultad"
        FROM Adscribe a
        JOIN Ruta r ON r.nombreR = a.nombreR AND r.nombreM = a.nombreM AND r.nombreE = a.nombreE
        WHERE a.codLicencia = :lic AND a.nroRegistro = :reg
        ORDER BY r.nombreR
        """,
        {"lic": cod_licencia, "reg": nro_registro},
    )

    try:
        experiencias = db.query(
            """
            SELECT titulo AS "titulo",
                   TO_CHAR(fechaActivacion, 'YYYY-MM-DD') AS "fechaActivacion",
                   TO_CHAR(fechaVencimiento, 'YYYY-MM-DD') AS "fechaVencimiento",
                   precioTotal AS "precioTotal",
                   descuento AS "descuento",
                   codPromocional AS "codPromocional"
            FROM Experiencia
            WHERE codLicencia = :lic AND nroRegistro = :reg
            ORDER BY fechaActivacion DESC
            """,
            {"lic": cod_licencia, "reg": nro_registro},
        )
    except OracleDatabaseError as err:
        if err.ora_code != "ORA-00942":
            raise
        experiencias = []

    return jsonify({"perfil": rows[0], "rutas": rutas, "experiencias": experiencias})


def create_guia_actor(body: dict) -> dict:
    cod_lic = validate_cod_licencia(_require_str(body, "codLicencia", "codLicencia"))
    nro_reg = validate_nro_registro(_require_str(body, "nroRegistro", "nroRegistro"))
    acred = _require_str(body, "acreditacion", "acreditacion")
    zona = _require_str(body, "zona", "zona")
    contrasena = _require_str(body, "contrasena", "contrasena")
    anos = parse_int(body.get("anosTrayectoria"), "anosTrayectoria", required=True)
    tarifa = parse_float(body.get("tarifa"), "tarifa", required=True)
    if anos < 0 or tarifa < 0:
        raise InvalidPayload("Los años de trayectoria y la tarifa deben ser mayores o iguales a 0.")

    especialidades = _split_tags(body.get("especialidades"))
    idiomas = _split_tags(body.get("idiomas"))
    hashed_pw = hash_password(contrasena)

    with db.transaction() as conn:
        with conn.cursor() as cur:
            id_out = cur.var(oracledb.NUMBER)
            cur.execute(
                "INSERT INTO Usuario (contrasena) VALUES (:contrasena) RETURNING id INTO :idOut",
                {"contrasena": hashed_pw, "idOut": id_out},
            )
            id_usuario = int(id_out.getvalue()[0] if isinstance(id_out.getvalue(), list) else id_out.getvalue())

            cur.execute(
                """
                INSERT INTO Guia (
                  codLicencia, nroRegistro, acreditacion, anosTrayectoria,
                  tarifa, zona, idUsuario
                ) VALUES (
                  :codLicencia, :nroRegistro, :acreditacion, :anosTrayectoria,
                  :tarifa, :zona, :idUsuario
                )
                """,
                {
                    "codLicencia": cod_lic,
                    "nroRegistro": nro_reg,
                    "acreditacion": acred,
                    "anosTrayectoria": anos,
                    "tarifa": tarifa,
                    "zona": zona,
                    "idUsuario": id_usuario,
                },
            )
            for esp in especialidades:
                cur.execute(
                    "INSERT INTO especialidades (codLicencia, nroRegistro, valor) VALUES (:lic, :reg, :val)",
                    {"lic": cod_lic, "reg": nro_reg, "val": esp},
                )
            for idm in idiomas:
                cur.execute(
                    "INSERT INTO idiomas (codLicencia, nroRegistro, valor) VALUES (:lic, :reg, :val)",
                    {"lic": cod_lic, "reg": nro_reg, "val": idm},
                )

    return {
        "message": "Guía registrado correctamente.",
        "idUsuario": id_usuario,
        "codLicencia": cod_lic,
        "nroRegistro": nro_reg,
        "actor": {
            "key": f"guia-{id_usuario}",
            "role": "Guia",
            "label": f"Guía {cod_lic}",
            "idUsuario": id_usuario,
            "codLicencia": cod_lic,
            "nroRegistro": nro_reg,
        },
    }


@bp.post("/guias")
def registrar_guia():
    body = request.get_json(force=True) or {}
    res = create_guia_actor(body)
    return jsonify({"message": res["message"], "idUsuario": res["idUsuario"], "codLicencia": res["codLicencia"], "nroRegistro": res["nroRegistro"]})


@bp.put("/guias/<cod_licencia>/<nro_registro>")
def actualizar_guia(cod_licencia: str, nro_registro: str):
    actor = current_actor() or {}
    if actor.get("role") != "Institucion":
        if actor.get("role") != "Guia" or actor.get("codLicencia") != cod_licencia or actor.get("nroRegistro") != nro_registro:
            return _deny_owner(f"/api/actores/guias/{cod_licencia}/{nro_registro}", "Solo puedes modificar tu propio perfil de guía.")
    body = request.get_json(force=True) or {}
    acred = _require_str(body, "acreditacion", "acreditacion")
    zona = _require_str(body, "zona", "zona")
    anos = parse_int(body.get("anosTrayectoria"), "anosTrayectoria", required=True)
    tarifa = parse_float(body.get("tarifa"), "tarifa", required=True)
    if anos < 0 or tarifa < 0:
        raise InvalidPayload("Los años de trayectoria y la tarifa deben ser mayores o iguales a 0.")

    especialidades = _split_tags(body.get("especialidades")) if "especialidades" in body else None
    idiomas = _split_tags(body.get("idiomas")) if "idiomas" in body else None

    with db.transaction() as conn:
        with conn.cursor() as cur:
            cur.execute(
                """
                UPDATE Guia
                   SET acreditacion = :acreditacion,
                       anosTrayectoria = :anosTrayectoria,
                       tarifa = :tarifa,
                       zona = :zona
                 WHERE codLicencia = :lic AND nroRegistro = :reg
                """,
                {
                    "lic": cod_licencia,
                    "reg": nro_registro,
                    "acreditacion": acred,
                    "anosTrayectoria": anos,
                    "tarifa": tarifa,
                    "zona": zona,
                },
            )
            if cur.rowcount == 0:
                return jsonify({"statusCode": 404, "message": "Guía no encontrado."}), 404
            if especialidades is not None:
                cur.execute("DELETE FROM especialidades WHERE codLicencia = :lic AND nroRegistro = :reg", {"lic": cod_licencia, "reg": nro_registro})
                for esp in especialidades:
                    cur.execute("INSERT INTO especialidades (codLicencia, nroRegistro, valor) VALUES (:lic, :reg, :val)", {"lic": cod_licencia, "reg": nro_registro, "val": esp})
            if idiomas is not None:
                cur.execute("DELETE FROM idiomas WHERE codLicencia = :lic AND nroRegistro = :reg", {"lic": cod_licencia, "reg": nro_registro})
                for idm in idiomas:
                    cur.execute("INSERT INTO idiomas (codLicencia, nroRegistro, valor) VALUES (:lic, :reg, :val)", {"lic": cod_licencia, "reg": nro_registro, "val": idm})

    return jsonify({"message": "Perfil del guía actualizado correctamente."})


# ==================== COMERCIOS (RF-27, RF-33, RF-36) ====================


@bp.get("/comercios/<rif_j>")
def perfil_comercio(rif_j: str):
    rows = db.query(
        """
        SELECT rifJ AS "rifJ",
               razonSocial AS "razonSocial",
               categoria AS "categoria",
               horario AS "horario",
               aforo AS "aforo",
               nroPSanitario AS "nroPSanitario",
               cuentaBancariaI AS "cuentaBancariaI",
               idUsuario AS "idUsuario"
        FROM Comercio
        WHERE rifJ = :rif
        """,
        {"rif": rif_j},
    )
    if not rows:
        return jsonify({"statusCode": 404, "message": "Comercio no encontrado."}), 404

    try:
        experiencias = db.query(
            """
            SELECT ex.titulo AS "titulo",
                   TO_CHAR(ex.fechaActivacion, 'YYYY-MM-DD') AS "fechaActivacion",
                   TO_CHAR(ex.fechaVencimiento, 'YYYY-MM-DD') AS "fechaVencimiento",
                   ex.precioTotal AS "precioTotal",
                   ex.descuento AS "descuento",
                   ex.cupoMaxParticipantes AS "cupoMaxParticipantes",
                   (SELECT COUNT(*) FROM canjea ca WHERE ca.titulo = ex.titulo AND ca.fechaActivacion = ex.fechaActivacion) AS "canjes"
            FROM Experiencia ex
            WHERE ex.rifJ = :rif
            ORDER BY ex.fechaActivacion DESC
            """,
            {"rif": rif_j},
        )
    except OracleDatabaseError as err:
        if err.ora_code != "ORA-00942":
            raise
        experiencias = []
    return jsonify({"perfil": _mask_comercio_row(rows[0], current_actor()), "experiencias": experiencias})


def create_comercio_actor(body: dict) -> dict:
    rif_j = validate_rif_comercio(_require_str(body, "rifJ", "rifJ"))
    razon = _require_str(body, "razonSocial", "razonSocial")
    categoria = _require_str(body, "categoria", "categoria")
    horario = _require_str(body, "horario", "horario")
    permiso = _require_str(body, "nroPSanitario", "nroPSanitario")
    cuenta = _require_str(body, "cuentaBancariaI", "cuentaBancariaI")
    contrasena = _require_str(body, "contrasena", "contrasena")
    aforo = parse_int(body.get("aforo"), "aforo", required=True)
    if aforo <= 0:
        raise InvalidPayload("El aforo del comercio debe ser mayor que 0.")

    hashed_pw = hash_password(contrasena)

    with db.transaction() as conn:
        with conn.cursor() as cur:
            id_out = cur.var(oracledb.NUMBER)
            cur.execute(
                "INSERT INTO Usuario (contrasena) VALUES (:contrasena) RETURNING id INTO :idOut",
                {"contrasena": hashed_pw, "idOut": id_out},
            )
            id_usuario = int(id_out.getvalue()[0] if isinstance(id_out.getvalue(), list) else id_out.getvalue())

            cur.execute(
                """
                INSERT INTO Comercio (
                  rifJ, razonSocial, categoria, horario, aforo,
                  nroPSanitario, cuentaBancariaI, idUsuario
                ) VALUES (
                  :rifJ, :razonSocial, :categoria, :horario, :aforo,
                  :nroPSanitario, :cuentaBancariaI, :idUsuario
                )
                """,
                {
                    "rifJ": rif_j,
                    "razonSocial": razon,
                    "categoria": categoria,
                    "horario": horario,
                    "aforo": aforo,
                    "nroPSanitario": permiso,
                    "cuentaBancariaI": cuenta,
                    "idUsuario": id_usuario,
                },
            )

    return {
        "message": "Comercio registrado correctamente.",
        "idUsuario": id_usuario,
        "rifJ": rif_j,
        "actor": {
            "key": f"com-{id_usuario}",
            "role": "Comercio",
            "label": f"{razon} · Comercio",
            "idUsuario": id_usuario,
            "rifJ": rif_j,
        },
    }


@bp.post("/comercios")
def registrar_comercio():
    body = request.get_json(force=True) or {}
    res = create_comercio_actor(body)
    return jsonify({"message": res["message"], "idUsuario": res["idUsuario"], "rifJ": res["rifJ"]})


@bp.put("/comercios/<rif_j>")
def actualizar_comercio(rif_j: str):
    actor = current_actor() or {}
    if actor.get("role") != "Institucion":
        if actor.get("role") != "Comercio" or actor.get("rifJ") != rif_j:
            return _deny_owner(f"/api/actores/comercios/{rif_j}", "Solo puedes modificar tu propio perfil de comercio.")
    body = request.get_json(force=True) or {}
    razon = _require_str(body, "razonSocial", "razonSocial")
    categoria = _require_str(body, "categoria", "categoria")
    horario = _require_str(body, "horario", "horario")
    permiso = _require_str(body, "nroPSanitario", "nroPSanitario")
    cuenta = _require_str(body, "cuentaBancariaI", "cuentaBancariaI")
    aforo = parse_int(body.get("aforo"), "aforo", required=True)
    if aforo <= 0:
        raise InvalidPayload("El aforo del comercio debe ser mayor que 0.")

    with db.transaction() as conn:
        with conn.cursor() as cur:
            cur.execute(
                """
                UPDATE Comercio
                   SET razonSocial = :razonSocial,
                       categoria = :categoria,
                       horario = :horario,
                       aforo = :aforo,
                       nroPSanitario = :nroPSanitario,
                       cuentaBancariaI = :cuentaBancariaI
                 WHERE rifJ = :rifJ
                """,
                {
                    "rifJ": rif_j,
                    "razonSocial": razon,
                    "categoria": categoria,
                    "horario": horario,
                    "aforo": aforo,
                    "nroPSanitario": permiso,
                    "cuentaBancariaI": cuenta,
                },
            )
            if cur.rowcount == 0:
                return jsonify({"statusCode": 404, "message": "Comercio no encontrado."}), 404
    return jsonify({"message": "Comercio actualizado correctamente."})


# ==================== INSTITUCIONES (RF-28, RF-33, RF-36) ====================


@bp.get("/instituciones/<rif_i>")
def perfil_institucion(rif_i: str):
    rows = db.query(
        """
        SELECT rifI AS "rifI",
               denomOf AS "denomOf",
               nivelTerritorial AS "nivelTerritorial",
               decretoAP AS "decretoAP",
               nomFuncionario AS "nomFuncionario",
               idUsuario AS "idUsuario"
        FROM Institucion
        WHERE rifI = :rif
        """,
        {"rif": rif_i},
    )
    if not rows:
        return jsonify({"statusCode": 404, "message": "Institución no encontrada."}), 404
    return jsonify({"perfil": rows[0]})


def create_institucion_actor(body: dict) -> dict:
    rif_i = validate_rif_institucion(_require_str(body, "rifI", "rifI"))
    denom = _require_str(body, "denomOf", "denomOf")
    nivel = _require_str(body, "nivelTerritorial", "nivelTerritorial")
    decreto = _require_str(body, "decretoAP", "decretoAP")
    funcionario = (body.get("nomFuncionario") or "").strip() or "Funcionario Responsable"
    contrasena = _require_str(body, "contrasena", "contrasena")
    hashed_pw = hash_password(contrasena)

    with db.transaction() as conn:
        with conn.cursor() as cur:
            id_out = cur.var(oracledb.NUMBER)
            cur.execute(
                "INSERT INTO Usuario (contrasena) VALUES (:contrasena) RETURNING id INTO :idOut",
                {"contrasena": hashed_pw, "idOut": id_out},
            )
            id_usuario = int(id_out.getvalue()[0] if isinstance(id_out.getvalue(), list) else id_out.getvalue())

            cur.execute(
                """
                INSERT INTO Institucion (rifI, denomOf, nivelTerritorial, decretoAP, nomFuncionario, idUsuario)
                VALUES (:rifI, :denomOf, :nivelTerritorial, :decretoAP, :nomFuncionario, :idUsuario)
                """,
                {
                    "rifI": rif_i,
                    "denomOf": denom,
                    "nivelTerritorial": nivel,
                    "decretoAP": decreto,
                    "nomFuncionario": funcionario,
                    "idUsuario": id_usuario,
                },
            )

    return {
        "message": "Institución registrada correctamente.",
        "idUsuario": id_usuario,
        "rifI": rif_i,
        "actor": {
            "key": f"inst-{id_usuario}",
            "role": "Institucion",
            "label": f"{denom} · Institución",
            "idUsuario": id_usuario,
            "rifI": rif_i,
        },
    }


@bp.post("/instituciones")
def registrar_institucion():
    body = request.get_json(force=True) or {}
    res = create_institucion_actor(body)
    return jsonify({"message": res["message"], "idUsuario": res["idUsuario"], "rifI": res["rifI"]})


@bp.put("/instituciones/<rif_i>")
def actualizar_institucion(rif_i: str):
    actor = current_actor() or {}
    if actor.get("role") != "Institucion" or actor.get("rifI") != rif_i:
        return _deny_owner(f"/api/actores/instituciones/{rif_i}", "Solo la propia institución puede modificar su ficha.")
    body = request.get_json(force=True) or {}
    denom = _require_str(body, "denomOf", "denomOf")
    nivel = _require_str(body, "nivelTerritorial", "nivelTerritorial")
    decreto = _require_str(body, "decretoAP", "decretoAP")
    funcionario = (body.get("nomFuncionario") or "").strip()

    with db.transaction() as conn:
        with conn.cursor() as cur:
            cur.execute(
                """
                UPDATE Institucion
                   SET denomOf = :denomOf,
                       nivelTerritorial = :nivelTerritorial,
                       decretoAP = :decretoAP,
                       nomFuncionario = COALESCE(:nomFuncionario, nomFuncionario)
                 WHERE rifI = :rifI
                """,
                {
                    "rifI": rif_i,
                    "denomOf": denom,
                    "nivelTerritorial": nivel,
                    "decretoAP": decreto,
                    "nomFuncionario": funcionario or None,
                },
            )
            if cur.rowcount == 0:
                return jsonify({"statusCode": 404, "message": "Institución no encontrada."}), 404
    return jsonify({"message": "Institución actualizada correctamente."})


# ==================== SEGURIDAD Y BAJAS (RF-36, RF-39, RF-47) ====================


@bp.patch("/usuarios/<int:id_usuario>/contrasena")
def cambiar_contrasena(id_usuario: int):
    actor = current_actor() or {}
    if not _is_owner_or_inst(actor, id_usuario):
        return _deny_owner(f"/api/actores/usuarios/{id_usuario}/contrasena", "No tienes permiso para cambiar la contraseña de otra cuenta.")
    body = request.get_json(force=True) or {}
    actual = _require_str(body, "contrasenaActual", "contrasenaActual")
    nueva = _require_str(body, "contrasenaNueva", "contrasenaNueva")
    if len(nueva) < 4:
        raise InvalidPayload("La nueva contraseña debe tener al menos 4 caracteres.")

    new_hash = hash_password(nueva)
    with db.transaction() as conn:
        with conn.cursor() as cur:
            cur.execute("SELECT contrasena FROM Usuario WHERE id = :id", {"id": id_usuario})
            row = cur.fetchone()
            if not row:
                raise InvalidPayload("El usuario no existe.")
            ok, _ = verify_password(actual, row[0])
            if not ok:
                raise InvalidPayload("La contraseña actual no coincide.")
            cur.execute(
                "UPDATE Usuario SET contrasena = :nueva WHERE id = :id",
                {"id": id_usuario, "nueva": new_hash},
            )
    return jsonify({"message": "Contraseña actualizada correctamente."})


def _count_if_table_exists(cur, sql: str, binds: dict) -> int:
    try:
        cur.execute(sql, binds)
        return int(cur.fetchone()[0])
    except oracledb.DatabaseError as err:
        err_obj = err.args[0] if err.args else None
        if getattr(err_obj, "code", None) == 942:
            return 0
        raise


@bp.delete("/usuarios/<int:id_usuario>")
def dar_baja_usuario(id_usuario: int):
    actor = current_actor() or {}
    if not _is_owner_or_inst(actor, id_usuario):
        return _deny_owner(f"/api/actores/usuarios/{id_usuario}", "No tienes permiso para dar de baja otra cuenta.")
    with db.transaction() as conn:
        with conn.cursor() as cur:
            # Identificar el subtipo y verificar dependencias operativas antes de eliminar
            cur.execute("SELECT docIdentidad FROM Visitante WHERE idUsuario = :id", {"id": id_usuario})
            vis = cur.fetchone()
            if vis:
                doc = vis[0]
                for tbl, col, label in [
                    ("Recorrido", "docIdentidadVis", "recorridos"),
                    ("RutaDinamica", "docIdentidadVis", "rutas dinámicas"),
                    ("CredencialAcceso", "docIdentidad", "credenciales"),
                    ("Evaluacion", "docIdentidad", "evaluaciones"),
                    ("canjea", "docIdentidad", "canjes de experiencias"),
                    ("Incidencia", "idUsuario", "incidencias reportadas"),
                ]:
                    val = id_usuario if col == "idUsuario" else doc
                    if _count_if_table_exists(cur, f"SELECT COUNT(*) FROM {tbl} WHERE {col} = :v", {"v": val}) > 0:
                        return jsonify({"statusCode": 409, "message": f"No se puede dar de baja al visitante porque tiene {label} asociados (integridad referencial)."}), 409
                cur.execute("DELETE FROM Visitante WHERE idUsuario = :id", {"id": id_usuario})

            cur.execute("SELECT codLicencia, nroRegistro FROM Guia WHERE idUsuario = :id", {"id": id_usuario})
            guia = cur.fetchone()
            if guia:
                lic, reg = guia[0], guia[1]
                for tbl, label in [
                    ("Adscribe", "rutas adscritas"),
                    ("Experiencia", "experiencias asociadas"),
                    ("CredencialAcceso", "credenciales validadas"),
                ]:
                    if _count_if_table_exists(cur, f"SELECT COUNT(*) FROM {tbl} WHERE codLicencia = :l AND nroRegistro = :r", {"l": lic, "r": reg}) > 0:
                        return jsonify({"statusCode": 409, "message": f"No se puede dar de baja al guía porque tiene {label}."}), 409
                if _count_if_table_exists(cur, "SELECT COUNT(*) FROM Incidencia WHERE idUsuario = :id", {"id": id_usuario}) > 0:
                    return jsonify({"statusCode": 409, "message": "No se puede dar de baja al guía porque tiene incidencias reportadas."}), 409
                cur.execute("DELETE FROM Guia WHERE idUsuario = :id", {"id": id_usuario})

            cur.execute("SELECT rifJ FROM Comercio WHERE idUsuario = :id", {"id": id_usuario})
            com = cur.fetchone()
            if com:
                rif = com[0]
                for tbl, label in [("Experiencia", "experiencias"), ("CredencialAcceso", "credenciales")]:
                    if _count_if_table_exists(cur, f"SELECT COUNT(*) FROM {tbl} WHERE rifJ = :rif", {"rif": rif}) > 0:
                        return jsonify({"statusCode": 409, "message": f"No se puede dar de baja al comercio porque tiene {label} asociadas."}), 409
                cur.execute("DELETE FROM Comercio WHERE idUsuario = :id", {"id": id_usuario})

            cur.execute("SELECT rifI FROM Institucion WHERE idUsuario = :id", {"id": id_usuario})
            inst = cur.fetchone()
            if inst:
                rif = inst[0]
                if _count_if_table_exists(
                    cur,
                    "SELECT COUNT(*) FROM Incidencia WHERE idUsuario = :id OR rifIVerifica = :rif OR rifICierra = :rif",
                    {"id": id_usuario, "rif": rif},
                ) > 0:
                    return jsonify({"statusCode": 409, "message": "No se puede dar de baja a la institución porque tiene incidencias vinculadas."}), 409
                cur.execute("DELETE FROM Institucion WHERE idUsuario = :id", {"id": id_usuario})

            cur.execute("DELETE FROM Usuario WHERE id = :id", {"id": id_usuario})
            if cur.rowcount == 0:
                return jsonify({"statusCode": 404, "message": "Usuario no encontrado."}), 404

    return jsonify({"message": "Cuenta y actor dados de baja correctamente."})


@bp.get("/reputacion")
def resumen_reputacion():
    try:
        guias_top = db.query(
            """
            SELECT g.codLicencia AS "codLicencia",
                   g.nroRegistro AS "nroRegistro",
                   g.zona AS "zona",
                   g.tarifa AS "tarifa",
                   g.anosTrayectoria AS "anosTrayectoria",
                   COUNT(DISTINCT ev.codResena) AS "totalEvaluaciones",
                   ROUND(AVG(ev.calificacion), 2) AS "promedioCalificacion",
                   ROUND(AVG(ev.indiceSeguridad), 2) AS "promedioSeguridad"
            FROM Guia g
            LEFT JOIN Adscribe a ON a.codLicencia = g.codLicencia AND a.nroRegistro = g.nroRegistro
            LEFT JOIN Evaluacion ev ON ev.nombreR = a.nombreR AND ev.nombreM = a.nombreM AND ev.nombreE = a.nombreE
            GROUP BY g.codLicencia, g.nroRegistro, g.zona, g.tarifa, g.anosTrayectoria
            ORDER BY "promedioCalificacion" DESC NULLS LAST, g.anosTrayectoria DESC
            """
        )
    except OracleDatabaseError as err:
        if err.ora_code != "ORA-00942":
            raise
        guias_top = db.query(
            """
            SELECT g.codLicencia AS "codLicencia",
                   g.nroRegistro AS "nroRegistro",
                   g.zona AS "zona",
                   g.tarifa AS "tarifa",
                   g.anosTrayectoria AS "anosTrayectoria",
                   0 AS "totalEvaluaciones",
                   NULL AS "promedioCalificacion",
                   NULL AS "promedioSeguridad"
            FROM Guia g
            ORDER BY g.anosTrayectoria DESC
            """
        )

    try:
        comercios_top = db.query(
            """
            SELECT c.rifJ AS "rifJ",
                   c.razonSocial AS "razonSocial",
                   c.categoria AS "categoria",
                   (SELECT COUNT(*) FROM Experiencia ex WHERE ex.rifJ = c.rifJ) AS "experiencias",
                   (SELECT COUNT(*) FROM Experiencia ex
                    JOIN canjea ca ON ca.titulo = ex.titulo AND ca.fechaActivacion = ex.fechaActivacion
                    WHERE ex.rifJ = c.rifJ) AS "canjesTotales",
                   (SELECT ROUND(AVG(ev.calificacion), 2) FROM Experiencia ex
                    JOIN Evaluacion ev ON ev.nombreR = ex.nombreR AND ev.nombreM = ex.nombreM AND ev.nombreE = ex.nombreE
                    WHERE ex.rifJ = c.rifJ) AS "promedioRutas"
            FROM Comercio c
            ORDER BY "canjesTotales" DESC, "promedioRutas" DESC NULLS LAST
            """
        )
    except OracleDatabaseError as err:
        if err.ora_code != "ORA-00942":
            raise
        comercios_top = db.query(
            """
            SELECT c.rifJ AS "rifJ",
                   c.razonSocial AS "razonSocial",
                   c.categoria AS "categoria",
                   0 AS "experiencias",
                   0 AS "canjesTotales",
                   NULL AS "promedioRutas"
            FROM Comercio c
            ORDER BY c.razonSocial
            """
        )

    try:
        visitantes_top = db.query(
            """
            SELECT v.docIdentidad AS "docIdentidad",
                   v.nombres || ' ' || v.apellidos AS "nombreCompleto",
                   COUNT(DISTINCT CASE WHEN r.completado = 'S' THEN r.idR END) AS "rutasCompletadas",
                   COUNT(DISTINCT ev.codResena) AS "evaluacionesHechas",
                   COUNT(DISTINCT ca.titulo || '|' || TO_CHAR(ca.fechaActivacion, 'YYYYMMDD')) AS "experienciasCanjeadas"
            FROM Visitante v
            LEFT JOIN Recorrido r ON r.docIdentidadVis = v.docIdentidad
            LEFT JOIN Evaluacion ev ON ev.docIdentidad = v.docIdentidad
            LEFT JOIN canjea ca ON ca.docIdentidad = v.docIdentidad
            GROUP BY v.docIdentidad, v.nombres, v.apellidos
            ORDER BY COUNT(DISTINCT CASE WHEN r.completado = 'S' THEN r.idR END) DESC, COUNT(DISTINCT ev.codResena) DESC
            """
        )
    except OracleDatabaseError as err:
        if err.ora_code != "ORA-00942":
            raise
        visitantes_top = db.query(
            """
            SELECT v.docIdentidad AS "docIdentidad",
                   v.nombres || ' ' || v.apellidos AS "nombreCompleto",
                   COUNT(DISTINCT CASE WHEN r.completado = 'S' THEN r.idR END) AS "rutasCompletadas",
                   0 AS "evaluacionesHechas",
                   0 AS "experienciasCanjeadas"
            FROM Visitante v
            LEFT JOIN Recorrido r ON r.docIdentidadVis = v.docIdentidad
            GROUP BY v.docIdentidad, v.nombres, v.apellidos
            ORDER BY COUNT(DISTINCT CASE WHEN r.completado = 'S' THEN r.idR END) DESC
            """
        )
    for vis in visitantes_top:
        vis["insignias"] = _build_visitor_badges(vis)

    return jsonify(
        {
            "guias": guias_top,
            "comercios": comercios_top,
            "visitantes": visitantes_top,
        }
    )
