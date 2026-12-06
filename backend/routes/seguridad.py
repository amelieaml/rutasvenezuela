from flask import Blueprint, jsonify, request
from backend.authz import actor_clearance_level, build_client_identifier, current_actor
from backend.db import db

bp = Blueprint("seguridad", __name__, url_prefix="/api/seguridad")


@bp.get("/mi-contexto")
def mi_contexto():
    actor = current_actor()
    role = (actor or {}).get("role") or "PUBLICO"
    oracle_ctx = None
    try:
        rows = db.query(
            """
            SELECT fn_rv_contexto_rol() AS "dbRol",
                   fn_rv_contexto_usuario_id() AS "dbUsuarioId",
                   fn_rv_nivel_clearance() AS "dbClearance",
                   SYS_CONTEXT('USERENV', 'CLIENT_IDENTIFIER') AS "clientIdentifier"
            FROM DUAL
            """
        )
        oracle_ctx = rows[0] if rows else None
    except Exception:
        oracle_ctx = None

    return jsonify(
        {
            "actor": actor,
            "clearance": actor_clearance_level(actor),
            "clientIdentifier": build_client_identifier(actor),
            "oracleContext": oracle_ctx,
            "oracleRole": f"rol_{role.lower()}" if role != "PUBLICO" else "rol_publico",
        }
    )


@bp.get("/auditoria")
def listar_auditoria():
    evento = (request.args.get("evento") or "").strip().upper()
    resultado = (request.args.get("resultado") or "").strip().upper()
    limit = min(max(int(request.args.get("limit") or 100), 1), 300)

    conds = []
    binds = {}
    if evento:
        conds.append("UPPER(evento) = :evento")
        binds["evento"] = evento
    if resultado:
        conds.append("UPPER(resultado) = :resultado")
        binds["resultado"] = resultado

    where = f"WHERE {' AND '.join(conds)}" if conds else ""
    rows = db.query(
        f"""
        SELECT idAuditoria AS "idAuditoria",
               TO_CHAR(fechaHora, 'YYYY-MM-DD HH24:MI:SS') AS "fechaHora",
               idUsuario AS "idUsuario",
               rolActor AS "rolActor",
               clasificacionNivel AS "clasificacionNivel",
               evento AS "evento",
               recurso AS "recurso",
               resultado AS "resultado",
               detalle AS "detalle",
               ipOrigen AS "ipOrigen",
               dbClientId AS "dbClientId"
        FROM VW_SEG_AUDITORIA
        {where}
        ORDER BY idAuditoria DESC
        FETCH FIRST {limit} ROWS ONLY
        """,
        binds,
    )

    roles_bd = db.query(
        """
        SELECT role AS "role"
        FROM session_roles
        """
    )
    vistas_seg = db.query(
        """
        SELECT view_name AS "viewName"
        FROM user_views
        WHERE view_name LIKE 'VW_SEG_%'
        ORDER BY view_name
        """
    )

    return jsonify(
        {
            "items": rows,
            "resumen": {
                "total": len(rows),
                "denegados": sum(1 for r in rows if r.get("resultado") == "DENEGADO"),
                "vistasSeguridad": [v["viewName"] for v in vistas_seg],
                "sessionRoles": [r["role"] for r in roles_bd],
            },
        }
    )
