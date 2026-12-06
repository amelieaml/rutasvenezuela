from flask import g, jsonify, request, session
from backend.db import db

PUBLIC_API_EXACT = {
    "/api/health",
    "/api/auth/me",
    "/api/auth/login",
    "/api/auth/registro",
    "/api/auth/logout",
}

REPORT_ROLES = {
    "rp01": {"Institucion"},
    "rp02": {"Institucion"},
    "rp03": {"Institucion"},
    "rp04": {"Institucion"},
    "rp05": {"Institucion"},
    "rp06": {"Institucion"},
    "rp07": {"Institucion", "Comercio", "Guia"},
    "rp08": {"Institucion", "Comercio"},
    "rp09": {"Institucion", "Guia"},
    "rp10": {"Institucion"},
    "mapa-afluencia": {"Institucion"},
}


def current_actor() -> dict | None:
    actor = session.get("actor")
    if isinstance(actor, dict) and actor.get("idUsuario"):
        return actor
    return None


def build_client_identifier(actor: dict | None) -> str | None:
    if not actor or not actor.get("idUsuario"):
        return None
    role = actor.get("role") or "Visitante"
    uid = actor.get("idUsuario")
    ident = (
        actor.get("docIdentidadVis")
        or actor.get("codLicencia")
        or actor.get("rifJ")
        or actor.get("rifI")
        or ""
    )
    return f"{role}:{uid}:{ident}"[:80]


def actor_clearance_level(actor: dict | None) -> dict:
    role = (actor or {}).get("role") or "PUBLICO"
    mapping = {
        "Institucion": {"nivel": "S", "nombre": "Restringido / Institucional", "grado": 3},
        "Comercio": {"nivel": "C", "nombre": "Confidencial / Comercio", "grado": 2},
        "Guia": {"nivel": "C", "nombre": "Confidencial / Guía", "grado": 2},
        "Visitante": {"nivel": "U/C", "nombre": "Personal / Visitante", "grado": 1},
    }
    return mapping.get(role, {"nivel": "U", "nombre": "Público", "grado": 0})


def log_audit(
    evento: str,
    recurso: str,
    resultado: str = "EXITO",
    detalle: str = "",
    nivel: str = "C",
    actor: dict | None = None,
) -> None:
    act = actor if actor is not None else current_actor()
    ip = (request.headers.get("X-Forwarded-For") or request.remote_addr or "")[:45]
    try:
        db.execute(
            """
            BEGIN
              sp_registrar_auditoria(
                p_id_usuario => :uid,
                p_rol        => :rol,
                p_nivel      => :nivel,
                p_evento     => :evento,
                p_recurso    => :recurso,
                p_resultado  => :resultado,
                p_detalle    => :detalle,
                p_ip         => :ip
              );
            END;
            """,
            {
                "uid": int(act["idUsuario"]) if act and act.get("idUsuario") else None,
                "rol": (act or {}).get("role") or "PUBLICO",
                "nivel": nivel if nivel in ("U", "C", "S") else "C",
                "evento": (evento or "EVENTO")[:60],
                "recurso": (recurso or "API")[:120],
                "resultado": resultado if resultado in ("EXITO", "DENEGADO", "ERROR") else "EXITO",
                "detalle": (detalle or "")[:400],
                "ip": ip,
            },
        )
    except Exception:
        # La auditoria nunca debe tumbar la respuesta principal si la BD esta desconectada
        pass


def _deny(status_code: int, message: str, recurso: str, actor: dict | None = None):
    log_audit(
        evento="ACCESO_DENEGADO",
        recurso=recurso,
        resultado="DENEGADO",
        detalle=message,
        nivel="S",
        actor=actor,
    )
    return jsonify({"statusCode": status_code, "message": message}), status_code


def _allowed_roles_for_request(path: str, method: str) -> set[str] | None:
    """Devuelve el conjunto de roles permitidos para la ruta API o None si basta estar autenticado."""
    is_write = method in ("POST", "PUT", "PATCH", "DELETE")

    if path.startswith("/api/seguridad/auditoria"):
        return {"Institucion"}

    if path.startswith("/api/jasper/") or path.startswith("/api/reportes/"):
        rp = path.rstrip("/").rsplit("/", 1)[-1].lower()
        if path.startswith("/api/jasper/status"):
            return {"Institucion", "Comercio", "Guia"}
        if rp in REPORT_ROLES:
            return REPORT_ROLES[rp]
        return {"Institucion"}

    if path.startswith("/api/territorio"):
        return {"Institucion"} if is_write else None

    if path.startswith("/api/hitos"):
        return {"Institucion"} if is_write else None

    if path.startswith("/api/anclajes"):
        return {"Institucion"} if is_write else {"Visitante", "Guia", "Institucion"}

    if path.startswith("/api/vias") or path.startswith("/api/paradas"):
        return {"Institucion"} if is_write else None

    if path.startswith("/api/rutas"):
        if path in ("/api/rutas/fijas", "/api/rutas/guias", "/api/rutas/transbordos"):
            return {"Institucion"}
        if path == "/api/rutas/dinamicas":
            return {"Visitante", "Guia", "Institucion"}
        if is_write:
            return {"Visitante", "Guia", "Institucion"}
        return None

    if path.startswith("/api/incidencias"):
        if method == "PATCH":
            return {"Institucion"}
        if method == "POST":
            return {"Visitante", "Guia", "Institucion"}
        return None

    if path.startswith("/api/recorridos"):
        if method == "GET":
            return {"Visitante", "Guia", "Institucion"}
        return {"Visitante", "Institucion"}

    if path.startswith("/api/experiencias"):
        if path == "/api/experiencias/canjear":
            return {"Visitante", "Comercio", "Institucion"}
        if is_write:
            return {"Comercio", "Guia", "Institucion"}
        return None

    if path.startswith("/api/credenciales"):
        if method == "POST":
            return {"Visitante", "Institucion"}
        if path.endswith("/canjear"):
            return {"Comercio", "Guia", "Institucion"}
        if path.endswith("/cancelar"):
            return {"Visitante", "Comercio", "Guia", "Institucion"}
        return None

    if path.startswith("/api/evaluaciones"):
        if path == "/api/evaluaciones/elegibles":
            return {"Visitante", "Institucion"}
        if is_write:
            return {"Visitante", "Institucion"}
        return None

    if path.startswith("/api/actores"):
        if method == "POST":
            return {"Institucion"}
        return None

    return None


def enforce_api_security():
    path = request.path
    if not path.startswith("/api/"):
        return None

    actor = current_actor()
    g.rv_client_identifier = build_client_identifier(actor)

    if path in PUBLIC_API_EXACT:
        return None

    if not actor:
        return _deny(401, "Debes iniciar sesión para acceder a este recurso.", path, actor=None)

    role = actor.get("role")
    allowed = _allowed_roles_for_request(path, request.method)
    if allowed is not None and role not in allowed:
        return _deny(
            403,
            f"Acceso denegado: tu rol ({role}) no tiene privilegios sobre {path}.",
            path,
            actor=actor,
        )

    # Registrar exportaciones de reportes PDF como evento auditable
    if path.startswith("/api/jasper/") and request.args.get("format", "pdf") == "pdf":
        log_audit(
            evento="EXPORT_PDF",
            recurso=path,
            resultado="EXITO",
            detalle=f"Descarga de reporte Jasper por rol {role}",
            nivel="C",
            actor=actor,
        )
    return None
