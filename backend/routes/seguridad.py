from flask import Blueprint, jsonify, request
from backend.authz import current_actor
from backend.db import db

bp = Blueprint("seguridad", __name__, url_prefix="/api/seguridad")


@bp.get("/mi-contexto")
def mi_contexto():
    actor = current_actor()
    role = (actor or {}).get("role") or "PUBLICO"
    return jsonify(
        {
            "actor": actor,
            "oracleRole": f"ROL_{role.upper()}",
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
               evento AS "evento",
               recurso AS "recurso",
               resultado AS "resultado",
               detalle AS "detalle",
               ipOrigen AS "ipOrigen"
        FROM AUDITORIA_SEGURIDAD
        {where}
        ORDER BY idAuditoria DESC
        FETCH FIRST {limit} ROWS ONLY
        """,
        binds,
    )

    roles_bd = db.query(
        """
        SELECT granted_role AS "role"
        FROM user_role_privs
        WHERE granted_role LIKE 'ROL_%'
        ORDER BY granted_role
        """
    )
    vistas_seg = db.query(
        """
        SELECT view_name AS "viewName"
        FROM user_views
        WHERE view_name LIKE 'V_SEG_%'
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
                "rolesOracle": [r["role"] for r in roles_bd],
            },
        }
    )
