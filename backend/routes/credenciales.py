import re
from datetime import datetime
from flask import Blueprint, jsonify, request
from backend.authz import current_actor, log_audit
from backend.db import db
from backend.validation import InvalidPayload, parse_date, parse_float, parse_int

bp = Blueprint("credenciales", __name__, url_prefix="/api/credenciales")

DAY_MAP = {
    0: "Lunes",
    1: "Martes",
    2: "Miercoles",
    3: "Jueves",
    4: "Viernes",
    5: "Sabado",
    6: "Domingo",
}


def _require_str(body: dict, key: str, label: str) -> str:
    val = (body.get(key) or "").strip()
    if not val:
        raise InvalidPayload(f"El campo '{label}' es obligatorio.")
    return val


@bp.get("")
def listar_credenciales():
    actor = current_actor() or {}
    role = actor.get("role")
    doc = (request.args.get("docIdentidad") or "").strip()
    estado = (request.args.get("estado") or "").strip()
    rif_j = (request.args.get("rifJ") or "").strip()
    cod_lic = (request.args.get("codLicencia") or "").strip()
    search = (request.args.get("search") or "").strip()

    # Aislamiento a nivel de fila segun rol activo
    if role == "Visitante":
        doc = actor.get("docIdentidadVis") or "__NONE__"
    elif role == "Comercio":
        rif_j = actor.get("rifJ") or "__NONE__"
    elif role == "Guia":
        cod_lic = actor.get("codLicencia") or "__NONE__"

    conds = []
    binds = {}
    if doc:
        conds.append("c.docIdentidad = :doc")
        binds["doc"] = doc
    if estado:
        est = estado.lower()
        if est in ("vencida", "vencido"):
            conds.append("(LOWER(c.estado) IN ('emitida', 'emitido') AND TRUNC(c.fecha) < TRUNC(SYSDATE)) OR LOWER(c.estado) IN ('vencida', 'vencido')")
        elif est in ("emitida", "emitido"):
            conds.append("LOWER(c.estado) IN ('emitida', 'emitido')")
        elif est in ("canjeada", "canjeado"):
            conds.append("LOWER(c.estado) IN ('canjeada', 'canjeado')")
        elif est in ("cancelada", "cancelado"):
            conds.append("LOWER(c.estado) IN ('cancelada', 'cancelado')")
        else:
            conds.append("LOWER(c.estado) = :estado")
            binds["estado"] = est
    if rif_j:
        conds.append("c.rifJ = :rifJ")
        binds["rifJ"] = rif_j
    if cod_lic:
        conds.append("c.codLicencia = :codLic")
        binds["codLic"] = cod_lic
    if search:
        conds.append(
            "(LOWER(c.codCredencial) LIKE :q OR LOWER(c.docIdentidad) LIKE :q "
            "OR LOWER(v.nombres || ' ' || v.apellidos) LIKE :q "
            "OR LOWER(COALESCE(c.nombreH, '')) LIKE :q OR LOWER(COALESCE(co.razonSocial, '')) LIKE :q)"
        )
        binds["q"] = f"%{search.lower()}%"

    where = f"WHERE {' AND '.join(conds)}" if conds else ""
    rows = db.query(
        f"""
        SELECT c.codCredencial AS "codCredencial",
               TO_CHAR(c.fecha, 'YYYY-MM-DD') AS "fecha",
               c.hora AS "hora",
               c.monto AS "monto",
               c.estado AS "estado",
               CASE WHEN LOWER(c.estado) IN ('emitida', 'emitido') AND TRUNC(c.fecha) < TRUNC(SYSDATE)
                    THEN 'Vencida' ELSE c.estado END AS "estadoEfectivo",
               c.cantBeneficiarios AS "cantBeneficiarios",
               c.docIdentidad AS "docIdentidad",
               v.nombres || ' ' || v.apellidos AS "nombreVisitante",
               c.codLicencia AS "codLicencia",
               c.nroRegistro AS "nroRegistro",
               c.rifJ AS "rifJ",
               co.razonSocial AS "nombreComercio",
               c.nombreH AS "nombreH",
               c.nombreP AS "nombreP",
               c.nombreMH AS "nombreMH",
               c.nombreEH AS "nombreEH",
               COALESCE(
                 co.razonSocial,
                 CASE WHEN c.codLicencia IS NOT NULL THEN 'Guia ' || c.codLicencia || ' (' || c.nroRegistro || ')' END
               ) AS "validador"
        FROM CredencialAcceso c
        JOIN Visitante v ON v.docIdentidad = c.docIdentidad
        LEFT JOIN Comercio co ON co.rifJ = c.rifJ
        {where}
        ORDER BY c.fecha DESC, c.codCredencial DESC
        """,
        binds,
    )
    return jsonify(rows)


@bp.get("/validar/<cod_credencial>")
def validar_credencial(cod_credencial: str):
    rows = db.query(
        """
        SELECT c.codCredencial AS "codCredencial",
               TO_CHAR(c.fecha, 'YYYY-MM-DD') AS "fecha",
               c.hora AS "hora",
               c.monto AS "monto",
               c.estado AS "estado",
               c.cantBeneficiarios AS "cantBeneficiarios",
               c.docIdentidad AS "docIdentidad",
               v.nombres || ' ' || v.apellidos AS "nombreVisitante",
               c.codLicencia AS "codLicencia",
               c.nroRegistro AS "nroRegistro",
               c.rifJ AS "rifJ",
               co.razonSocial AS "nombreComercio",
               c.nombreH AS "nombreH",
               c.nombreP AS "nombreP",
               c.nombreMH AS "nombreMH",
               c.nombreEH AS "nombreEH",
               h.libreAcceso AS "libreAcceso"
        FROM CredencialAcceso c
        JOIN Visitante v ON v.docIdentidad = c.docIdentidad
        LEFT JOIN Comercio co ON co.rifJ = c.rifJ
        LEFT JOIN Hito h ON h.nombreH = c.nombreH AND h.nombreP = c.nombreP AND h.nombreM = c.nombreMH AND h.nombreE = c.nombreEH
        WHERE UPPER(c.codCredencial) = UPPER(:cod)
        """,
        {"cod": cod_credencial.strip()},
    )
    if not rows:
        return jsonify({"autentica": False, "message": "Credencial no encontrada en el sistema."}), 404

    cred = rows[0]
    actor = current_actor() or {}
    role = actor.get("role")
    if role == "Visitante" and cred.get("docIdentidad") != actor.get("docIdentidadVis"):
        log_audit("ACCESO_DENEGADO", f"/api/credenciales/validar/{cod_credencial}", "DENEGADO", "Consulta de credencial ajena por visitante", nivel="S")
        return jsonify({"statusCode": 403, "message": "Solo puedes consultar tus propias credenciales."}), 403
    if role == "Comercio" and cred.get("rifJ") != actor.get("rifJ"):
        log_audit("ACCESO_DENEGADO", f"/api/credenciales/validar/{cod_credencial}", "DENEGADO", "Validación de credencial de otro comercio", nivel="S")
        return jsonify({"statusCode": 403, "message": "Esta credencial pertenece a otro comercio aliado."}), 403
    if role == "Guia" and cred.get("codLicencia") != actor.get("codLicencia"):
        log_audit("ACCESO_DENEGADO", f"/api/credenciales/validar/{cod_credencial}", "DENEGADO", "Validación de credencial de otro guía", nivel="S")
        return jsonify({"statusCode": 403, "message": "Esta credencial está asignada a otro guía."}), 403

    horario_valido = True
    horario_detalle = "Sin restricción de horario"

    if cred.get("nombreH") and cred.get("libreAcceso") == "N":
        dt = datetime.strptime(cred["fecha"], "%Y-%m-%d")
        dia_es = DAY_MAP[dt.weekday()]
        cnt = db.query(
            """
            SELECT COUNT(*) AS N
            FROM Horario
            WHERE nombreH = :nombreH AND nombreP = :nombreP
              AND nombreM = :nombreM AND nombreE = :nombreE
              AND dia = :dia
              AND :hora BETWEEN horaApertura AND horaCierre
            """,
            {
                "nombreH": cred["nombreH"],
                "nombreP": cred["nombreP"],
                "nombreM": cred["nombreMH"],
                "nombreE": cred["nombreEH"],
                "dia": dia_es,
                "hora": cred["hora"],
            },
        )
        horario_valido = bool(cnt and int(cnt[0]["N"]) > 0)
        horario_detalle = (
            f"Dentro del horario del {dia_es} ({cred['hora']})"
            if horario_valido
            else f"Fuera del horario autorizado del hito para el día {dia_es} a las {cred['hora']}"
        )

    cred["autentica"] = True
    cred["horarioValido"] = horario_valido
    cred["horarioDetalle"] = horario_detalle
    return jsonify(cred)


@bp.post("")
def emitir_credencial():
    actor = current_actor() or {}
    body = request.get_json(force=True) or {}
    doc = (
        actor.get("docIdentidadVis")
        if actor.get("role") == "Visitante"
        else _require_str(body, "docIdentidad", "docIdentidad")
    )
    fecha = parse_date(body.get("fecha"), "fecha", required=True)
    hora = _require_str(body, "hora", "hora")
    if not re.fullmatch(r"([01]\d|2[0-3]):[0-5]\d", hora):
        raise InvalidPayload("La hora debe tener formato HH:MM (24 horas).")

    monto = parse_float(body.get("monto"), "monto", required=True)
    benef = parse_int(body.get("cantBeneficiarios"), "cantBeneficiarios", required=True)
    if monto < 0 or benef < 1:
        raise InvalidPayload("El monto debe ser >= 0 y los beneficiarios >= 1.")

    cod_lic = (body.get("codLicencia") or "").strip() or None
    nro_reg = (body.get("nroRegistro") or "").strip() or None
    rif_j = (body.get("rifJ") or "").strip() or None

    if not rif_j and not (cod_lic and nro_reg):
        raise InvalidPayload("Debe indicar un comercio aliado (rifJ) o un guía validador.")
    if rif_j and (cod_lic or nro_reg):
        raise InvalidPayload("La credencial debe asociarse a un guía o a un comercio, no a ambos.")
    if (cod_lic and not nro_reg) or (nro_reg and not cod_lic):
        raise InvalidPayload("Debe indicar tanto código de licencia como número de registro del guía.")

    nombre_h = (body.get("nombreH") or "").strip() or None
    nombre_p = (body.get("nombreP") or "").strip() or None
    nombre_mh = (body.get("nombreMH") or body.get("nombreM") or "").strip() or None
    nombre_eh = (body.get("nombreEH") or body.get("nombreE") or "").strip() or None
    hito_vals = [nombre_h, nombre_p, nombre_mh, nombre_eh]
    if any(hito_vals) and not all(hito_vals):
        raise InvalidPayload("Los datos del hito están incompletos.")

    cod_cred = (body.get("codCredencial") or "").strip()
    if not cod_cred:
        cod_cred = f"CRED-{datetime.now().strftime('%y%m%d%H%M%S')}"

    db.execute(
        """
        INSERT INTO CredencialAcceso (
          codCredencial, fecha, hora, monto, estado, cantBeneficiarios,
          docIdentidad, codLicencia, nroRegistro, rifJ,
          nombreH, nombreP, nombreMH, nombreEH
        ) VALUES (
          :codCredencial, :fecha, :hora, :monto, 'emitido', :cantBeneficiarios,
          :docIdentidad, :codLicencia, :nroRegistro, :rifJ,
          :nombreH, :nombreP, :nombreMH, :nombreEH
        )
        """,
        {
            "codCredencial": cod_cred,
            "fecha": fecha,
            "hora": hora,
            "monto": monto,
            "cantBeneficiarios": benef,
            "docIdentidad": doc,
            "codLicencia": cod_lic,
            "nroRegistro": nro_reg,
            "rifJ": rif_j,
            "nombreH": nombre_h,
            "nombreP": nombre_p,
            "nombreMH": nombre_mh,
            "nombreEH": nombre_eh,
        },
    )
    return jsonify({"message": "Credencial digital emitida correctamente.", "codCredencial": cod_cred})


@bp.patch("/<cod_credencial>/canjear")
def canjear_credencial(cod_credencial: str):
    actor = current_actor() or {}
    role = actor.get("role")
    with db.transaction() as conn:
        with conn.cursor() as cur:
            cur.execute(
                """
                SELECT estado, TO_CHAR(fecha, 'YYYY-MM-DD'), hora,
                       nombreH, nombreP, nombreMH, nombreEH,
                       rifJ, codLicencia
                FROM CredencialAcceso
                WHERE codCredencial = :cod
                FOR UPDATE
                """,
                {"cod": cod_credencial},
            )
            row = cur.fetchone()
            if not row:
                return jsonify({"statusCode": 404, "message": "Credencial no encontrada."}), 404

            estado, fecha_str, hora, nombre_h, nombre_p, nombre_mh, nombre_eh, owner_rif, owner_lic = row
            if role == "Comercio" and owner_rif != actor.get("rifJ"):
                log_audit("ACCESO_DENEGADO", f"/api/credenciales/{cod_credencial}/canjear", "DENEGADO", "Intento de canje por otro comercio", nivel="S")
                return jsonify({"statusCode": 403, "message": "Solo puedes canjear credenciales emitidas para tu comercio."}), 403
            if role == "Guia" and owner_lic != actor.get("codLicencia"):
                log_audit("ACCESO_DENEGADO", f"/api/credenciales/{cod_credencial}/canjear", "DENEGADO", "Intento de canje por otro guía", nivel="S")
                return jsonify({"statusCode": 403, "message": "Solo puedes canjear credenciales asignadas a tu licencia."}), 403
            if estado.lower() not in ("emitida", "emitido"):
                raise InvalidPayload(f"La credencial ya se encuentra en estado '{estado}' y no puede canjearse nuevamente.")

            if nombre_h:
                cur.execute(
                    """
                    SELECT libreAcceso FROM Hito
                    WHERE nombreH = :nh AND nombreP = :np AND nombreM = :nm AND nombreE = :ne
                    """,
                    {"nh": nombre_h, "np": nombre_p, "nm": nombre_mh, "ne": nombre_eh},
                )
                h_row = cur.fetchone()
                if h_row and str(h_row[0]).upper() in ("N", "0"):
                    dt = datetime.strptime(fecha_str, "%Y-%m-%d")
                    dia_es = DAY_MAP[dt.weekday()]
                    cur.execute(
                        """
                        SELECT COUNT(*) FROM Horario
                        WHERE nombreH = :nh AND nombreP = :np AND nombreM = :nm AND nombreE = :ne
                          AND dia = :dia AND :hora BETWEEN horaApertura AND horaCierre
                        """,
                        {
                            "nh": nombre_h,
                            "np": nombre_p,
                            "nm": nombre_mh,
                            "ne": nombre_eh,
                            "dia": dia_es,
                            "hora": hora,
                        },
                    )
                    if cur.fetchone()[0] == 0:
                        raise InvalidPayload(
                            f"La credencial está fuera del horario autorizado del hito para el día {dia_es} ({hora})."
                        )

            cur.execute(
                "UPDATE CredencialAcceso SET estado = 'canjeado' WHERE codCredencial = :cod",
                {"cod": cod_credencial},
            )

    return jsonify({"message": "Credencial validada y canjeada exitosamente."})


@bp.patch("/<cod_credencial>/cancelar")
def cancelar_credencial(cod_credencial: str):
    actor = current_actor() or {}
    role = actor.get("role")
    with db.transaction() as conn:
        with conn.cursor() as cur:
            cur.execute(
                "SELECT docIdentidad, rifJ, codLicencia FROM CredencialAcceso WHERE codCredencial = :cod",
                {"cod": cod_credencial},
            )
            owner = cur.fetchone()
            if not owner:
                return jsonify({"statusCode": 404, "message": "Credencial no encontrada."}), 404
            doc_o, rif_o, lic_o = owner
            if role == "Visitante" and doc_o != actor.get("docIdentidadVis"):
                log_audit("ACCESO_DENEGADO", f"/api/credenciales/{cod_credencial}/cancelar", "DENEGADO", "Cancelación de credencial ajena", nivel="S")
                return jsonify({"statusCode": 403, "message": "Solo puedes cancelar tus propias credenciales."}), 403
            if role == "Comercio" and rif_o != actor.get("rifJ"):
                log_audit("ACCESO_DENEGADO", f"/api/credenciales/{cod_credencial}/cancelar", "DENEGADO", "Cancelación de credencial de otro comercio", nivel="S")
                return jsonify({"statusCode": 403, "message": "Solo puedes cancelar credenciales de tu comercio."}), 403
            if role == "Guia" and lic_o != actor.get("codLicencia"):
                log_audit("ACCESO_DENEGADO", f"/api/credenciales/{cod_credencial}/cancelar", "DENEGADO", "Cancelación de credencial de otro guía", nivel="S")
                return jsonify({"statusCode": 403, "message": "Solo puedes cancelar credenciales de tu licencia."}), 403
            cur.execute(
                """
                UPDATE CredencialAcceso
                   SET estado = 'cancelado'
                 WHERE codCredencial = :cod AND LOWER(estado) IN ('emitida', 'emitido')
                """,
                {"cod": cod_credencial},
            )
            if cur.rowcount == 0:
                raise InvalidPayload("La credencial no existe o no se encuentra en estado Emitida.")
    return jsonify({"message": "Credencial cancelada correctamente."})
