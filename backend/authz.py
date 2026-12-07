from flask import jsonify, request, session
from backend.db import db

# Endpoints que no requieren sesion (solo bienvenida, login, registro y estado)
PUBLIC_ENDPOINTS = {
    "/api/health",
    "/api/auth/me",
    "/api/auth/login",
    "/api/auth/registro",
    "/api/auth/logout",
}

# Reportes permitidos segun el rol
REPORTES_POR_ROL = {
    "Visitante": set(),
    "Comercio": {"rp07", "rp08"},
    "Guia": {"rp07", "rp09"},
    "Institucion": {
        "rp01", "rp02", "rp03", "rp04", "rp05",
        "rp06", "rp07", "rp08", "rp09", "rp10", "mapa-afluencia",
    },
}


def current_actor() -> dict | None:
    actor = session.get("actor")
    if isinstance(actor, dict) and actor.get("idUsuario"):
        return actor
    return None


def log_audit(
    evento: str,
    recurso: str,
    resultado: str = "EXITO",
    detalle: str = "",
    nivel: str | None = None,  # argumento opcional por compatibilidad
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
                "evento": (evento or "EVENTO")[:60],
                "recurso": (recurso or "API")[:120],
                "resultado": resultado if resultado in ("EXITO", "DENEGADO", "ERROR") else "EXITO",
                "detalle": (detalle or "")[:400],
                "ip": ip,
            },
        )
    except Exception:
        pass


def _deny(status_code: int, message: str, recurso: str, actor: dict | None = None):
    log_audit("ACCESO_DENEGADO", recurso, "DENEGADO", message, actor=actor)
    return jsonify({"statusCode": status_code, "message": message}), status_code


def _allowed_roles(path: str, method: str) -> set[str] | None:
    """Matriz simple de permisos por rol para cada recurso API."""
    is_write = method in ("POST", "PUT", "PATCH", "DELETE")

    if path.startswith("/api/seguridad/auditoria"):
        return {"Institucion"}

    if (
        path.startswith("/api/jasper/")
        or path.startswith("/api/reportes/")
        or path.startswith("/api/reportes-sistema/")
    ):
        rp = path.rstrip("/").rsplit("/", 1)[-1].lower()
        if path.startswith("/api/jasper/status"):
            return {"Institucion", "Comercio", "Guia"}
        return {rol for rol, rps in REPORTES_POR_ROL.items() if rp in rps} or {"Institucion"}

    if path.startswith("/api/territorio") or path.startswith("/api/hitos") or path.startswith("/api/vias") or path.startswith("/api/paradas"):
        return {"Institucion"} if is_write else None

    if path.startswith("/api/anclajes"):
        return {"Institucion"} if is_write else {"Visitante", "Guia", "Institucion"}

    if path.startswith("/api/rutas"):
        if path in ("/api/rutas/fijas", "/api/rutas/guias", "/api/rutas/transbordos"):
            return {"Institucion"}
        return {"Visitante", "Guia", "Institucion"} if is_write else None

    if path.startswith("/api/incidencias"):
        if method == "PATCH":
            return {"Institucion"}
        if method == "POST":
            return {"Visitante", "Guia", "Institucion"}
        return None

    if path.startswith("/api/recorridos"):
        return {"Visitante", "Guia", "Institucion"} if method == "GET" else {"Visitante", "Institucion"}

    if path.startswith("/api/experiencias"):
        if path == "/api/experiencias/canjear":
            return {"Visitante", "Comercio", "Institucion"}
        return {"Comercio", "Guia", "Institucion"} if is_write else None

    if path.startswith("/api/credenciales"):
        if method == "POST":
            return {"Visitante", "Institucion"}
        if path.endswith("/canjear"):
            return {"Comercio", "Guia", "Institucion"}
        if path.endswith("/cancelar"):
            return {"Visitante", "Comercio", "Guia", "Institucion"}
        return None

    if path.startswith("/api/evaluaciones"):
        if path == "/api/evaluaciones/elegibles" or is_write:
            return {"Visitante", "Institucion"}
        return None

    if path.startswith("/api/actores") and method == "POST":
        return {"Institucion"}

    return None


def enforce_api_security():
    path = request.path
    if not path.startswith("/api/") or path in PUBLIC_ENDPOINTS:
        return None

    actor = current_actor()
    if not actor:
        return _deny(401, "Debes iniciar sesión para acceder a este recurso.", path, actor=None)

    role = actor.get("role")
    allowed = _allowed_roles(path, request.method)
    if allowed is not None and role not in allowed:
        return _deny(403, f"Acceso denegado: tu rol ({role}) no tiene permiso sobre {path}.", path, actor=actor)

    if path.startswith("/api/jasper/") and request.args.get("format", "pdf") == "pdf":
        log_audit("EXPORT_PDF", path, "EXITO", f"Reporte PDF descargado por {role}", actor=actor)
    return None
