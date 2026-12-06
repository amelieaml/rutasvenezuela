from flask import Blueprint, jsonify, request, session
from backend.authz import log_audit
from backend.db import db
from backend.routes.actores import (
    create_comercio_actor,
    create_guia_actor,
    create_institucion_actor,
    create_visitante_actor,
)
from backend.security import hash_password, verify_password
from backend.validation import InvalidPayload

bp = Blueprint("auth", __name__, url_prefix="/api/auth")


def _resolve_actor_by_user_id(id_usuario: int) -> dict | None:
    vis = db.query(
        """
        SELECT docIdentidad AS "docIdentidad",
               nombres || ' ' || apellidos AS "nombreCompleto",
               idUsuario AS "idUsuario"
        FROM Visitante
        WHERE idUsuario = :id
        """,
        {"id": id_usuario},
    )
    if vis:
        v = vis[0]
        return {
            "key": f"vis-{id_usuario}",
            "role": "Visitante",
            "label": f"{v['nombreCompleto']} · Visitante",
            "idUsuario": int(v["idUsuario"]),
            "docIdentidadVis": v["docIdentidad"],
        }

    guia = db.query(
        """
        SELECT codLicencia AS "codLicencia",
               nroRegistro AS "nroRegistro",
               zona AS "zona",
               idUsuario AS "idUsuario"
        FROM Guia
        WHERE idUsuario = :id
        """,
        {"id": id_usuario},
    )
    if guia:
        g = guia[0]
        return {
            "key": f"guia-{id_usuario}",
            "role": "Guia",
            "label": f"Guía {g['codLicencia']}",
            "idUsuario": int(g["idUsuario"]),
            "codLicencia": g["codLicencia"],
            "nroRegistro": g["nroRegistro"],
        }

    com = db.query(
        """
        SELECT rifJ AS "rifJ",
               razonSocial AS "razonSocial",
               idUsuario AS "idUsuario"
        FROM Comercio
        WHERE idUsuario = :id
        """,
        {"id": id_usuario},
    )
    if com:
        c = com[0]
        return {
            "key": f"com-{id_usuario}",
            "role": "Comercio",
            "label": f"{c['razonSocial']} · Comercio",
            "idUsuario": int(c["idUsuario"]),
            "rifJ": c["rifJ"],
        }

    inst = db.query(
        """
        SELECT rifI AS "rifI",
               denomOf AS "denomOf",
               idUsuario AS "idUsuario"
        FROM Institucion
        WHERE idUsuario = :id
        """,
        {"id": id_usuario},
    )
    if inst:
        i = inst[0]
        return {
            "key": f"inst-{id_usuario}",
            "role": "Institucion",
            "label": f"{i['denomOf']} · Institución",
            "idUsuario": int(i["idUsuario"]),
            "rifI": i["rifI"],
        }

    return None


def _find_user_candidates(identificador: str) -> list[dict]:
    ident = identificador.strip()
    if not ident:
        return []

    if ident.isdigit():
        rows = db.query(
            'SELECT id AS "id", contrasena AS "contrasena" FROM Usuario WHERE id = :id',
            {"id": int(ident)},
        )
        if rows:
            return rows

    return db.query(
        """
        SELECT DISTINCT u.id AS "id", u.contrasena AS "contrasena"
        FROM Usuario u
        LEFT JOIN Visitante v ON v.idUsuario = u.id
        LEFT JOIN Guia g ON g.idUsuario = u.id
        LEFT JOIN Comercio c ON c.idUsuario = u.id
        LEFT JOIN Institucion i ON i.idUsuario = u.id
        WHERE UPPER(v.docIdentidad) = UPPER(:ident)
           OR UPPER(g.codLicencia) = UPPER(:ident)
           OR UPPER(g.nroRegistro) = UPPER(:ident)
           OR UPPER(c.rifJ) = UPPER(:ident)
           OR UPPER(i.rifI) = UPPER(:ident)
        """,
        {"ident": ident},
    )


@bp.get("/me")
def sesion_actual():
    sess_actor = session.get("actor")
    if not sess_actor or not sess_actor.get("idUsuario"):
        return jsonify({"authenticated": False, "actor": None})

    try:
        fresh = _resolve_actor_by_user_id(int(sess_actor["idUsuario"]))
    except Exception:
        return jsonify({"authenticated": True, "actor": sess_actor})

    if not fresh:
        session.pop("actor", None)
        return jsonify({"authenticated": False, "actor": None})

    session["actor"] = fresh
    return jsonify({"authenticated": True, "actor": fresh})


@bp.post("/login")
def login():
    body = request.get_json(force=True) or {}
    identificador = (body.get("identificador") or "").strip()
    contrasena = body.get("contrasena") or ""
    if not identificador or not contrasena:
        raise InvalidPayload("Debes ingresar tu identificador y contraseña.")

    candidates = _find_user_candidates(identificador)
    if not candidates:
        log_audit("LOGIN_FAIL", "/api/auth/login", "DENEGADO", f"Identificador no encontrado: {identificador}", nivel="S")
        return jsonify({"statusCode": 401, "message": "Credenciales inválidas."}), 401

    if len(candidates) > 1:
        raise InvalidPayload("El identificador coincide con varios registros; usa tu licencia o ID de usuario.")

    user = candidates[0]
    ok, needs_rehash = verify_password(contrasena, user["contrasena"])
    if not ok:
        log_audit("LOGIN_FAIL", "/api/auth/login", "DENEGADO", f"Contraseña incorrecta para {identificador}", nivel="S")
        return jsonify({"statusCode": 401, "message": "Credenciales inválidas."}), 401

    user_id = int(user["id"])
    if needs_rehash:
        db.execute(
            "UPDATE Usuario SET contrasena = :h WHERE id = :id",
            {"h": hash_password(contrasena), "id": user_id},
        )

    actor = _resolve_actor_by_user_id(user_id)
    if not actor:
        return jsonify({"statusCode": 403, "message": "La cuenta no tiene un perfil de actor asociado."}), 403

    session["actor"] = actor
    log_audit("LOGIN_OK", "/api/auth/login", "EXITO", f"Inicio de sesión exitoso: {actor['label']}", nivel="C", actor=actor)
    return jsonify({"message": f"Bienvenido, {actor['label']}.", "actor": actor})


@bp.post("/registro")
def registro():
    body = request.get_json(force=True) or {}
    tipo = (body.get("tipo") or "").strip().lower()
    contrasena = body.get("contrasena") or ""
    confirmar = body.get("confirmarContrasena")

    if len(contrasena) < 6:
        raise InvalidPayload("La contraseña debe tener al menos 6 caracteres.")
    if confirmar is not None and contrasena != confirmar:
        raise InvalidPayload("Las contraseñas no coinciden.")

    creators = {
        "visitante": create_visitante_actor,
        "guia": create_guia_actor,
        "comercio": create_comercio_actor,
        "institucion": create_institucion_actor,
    }
    creator = creators.get(tipo)
    if not creator:
        raise InvalidPayload("Tipo de cuenta inválido. Debe ser visitante, guia, comercio o institucion.")

    res = creator(body)
    actor = res["actor"]
    session["actor"] = actor
    log_audit("REGISTRO", "/api/auth/registro", "EXITO", f"Cuenta registrada: {actor['label']}", nivel="C", actor=actor)
    return jsonify({"message": "Cuenta creada e iniciada correctamente.", "actor": actor}), 201


@bp.post("/logout")
def logout():
    actor = session.pop("actor", None)
    if actor:
        log_audit("LOGOUT", "/api/auth/logout", "EXITO", f"Cierre de sesión: {actor.get('label', '')}", nivel="U", actor=actor)
    return jsonify({"message": "Sesión cerrada correctamente."})
