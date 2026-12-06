import uuid
import oracledb
from flask import Blueprint, jsonify, request
from backend.db import db
from backend.validation import InvalidPayload, parse_date, parse_float, parse_int

bp = Blueprint("m3", __name__, url_prefix="/api")


def _clean_list(raw) -> list[str]:
    if isinstance(raw, list):
        items = [str(x).strip() for x in raw if str(x).strip()]
    elif isinstance(raw, str):
        items = [x.strip() for x in raw.split(",") if x.strip()]
    else:
        items = []
    return list(dict.fromkeys(items))


def _build_actor_payload(role: str, row: dict) -> dict:
    if role == "Visitante":
        return {
            "key": f"vis-{row['idUsuario']}",
            "role": "Visitante",
            "label": f"{row['nombres']} {row['apellidos']} · Visitante",
            "idUsuario": int(row["idUsuario"]),
            "docIdentidadVis": row["docIdentidad"],
        }
    if role == "Guia":
        return {
            "key": f"guia-{row['idUsuario']}",
            "role": "Guia",
            "label": f"Guía {row['codLicencia']} ({row['nroRegistro']})",
            "idUsuario": int(row["idUsuario"]),
            "codLicencia": row["codLicencia"],
            "nroRegistro": row["nroRegistro"],
        }
    if role == "Comercio":
        return {
            "key": f"com-{row['idUsuario']}",
            "role": "Comercio",
            "label": f"{row['razonSocial']} · Comercio",
            "idUsuario": int(row["idUsuario"]),
            "rifJ": row["rifJ"],
        }
    return {
        "key": f"inst-{row['idUsuario']}",
        "role": "Institucion",
        "label": f"{row['denomOf']} · Institución",
        "idUsuario": int(row["idUsuario"]),
        "rifI": row["rifI"],
    }


# =====================================================================
# AUTH: LOGIN Y REGISTRO (RF-25, RF-26, RF-27, RF-28, RF-29)
# =====================================================================

@bp.post("/auth/login")
def auth_login():
    body = request.get_json(force=True) or {}
    role = (body.get("role") or "").strip()
    identificador = (body.get("identificador") or "").strip()
    contrasena = body.get("contrasena") or ""

    if not role or not identificador or not contrasena:
        raise InvalidPayload("Debe indicar tipo de actor, identificador y contraseña.")

    queries = {
        "Visitante": """
            SELECT v.docIdentidad AS "docIdentidad", v.nombres AS "nombres",
                   v.apellidos AS "apellidos", v.idUsuario AS "idUsuario", u.contrasena AS "contrasena"
            FROM Visitante v JOIN Usuario u ON u.id = v.idUsuario
            WHERE UPPER(v.docIdentidad) = UPPER(:ident)
        """,
        "Guia": """
            SELECT g.codLicencia AS "codLicencia", g.nroRegistro AS "nroRegistro",
                   g.idUsuario AS "idUsuario", u.contrasena AS "contrasena"
            FROM Guia g JOIN Usuario u ON u.id = g.idUsuario
            WHERE UPPER(g.codLicencia) = UPPER(:ident) OR UPPER(g.nroRegistro) = UPPER(:ident)
        """,
        "Comercio": """
            SELECT c.rifJ AS "rifJ", c.razonSocial AS "razonSocial",
                   c.idUsuario AS "idUsuario", u.contrasena AS "contrasena"
            FROM Comercio c JOIN Usuario u ON u.id = c.idUsuario
            WHERE UPPER(c.rifJ) = UPPER(:ident)
        """,
        "Institucion": """
            SELECT i.rifI AS "rifI", i.denomOf AS "denomOf",
                   i.idUsuario AS "idUsuario", u.contrasena AS "contrasena"
            FROM Institucion i JOIN Usuario u ON u.id = i.idUsuario
            WHERE UPPER(i.rifI) = UPPER(:ident)
        """,
    }
    sql = queries.get(role)
    if not sql:
        raise InvalidPayload("Tipo de actor inválido.")

    rows = db.query(sql, {"ident": identificador})
    if not rows or rows[0]["contrasena"] != contrasena:
        return jsonify({"statusCode": 401, "message": "Identificador o contraseña incorrectos."}), 401

    return jsonify({"message": "Sesión iniciada correctamente.", "actor": _build_actor_payload(role, rows[0])})


@bp.post("/auth/registro")
def auth_registro():
    body = request.get_json(force=True) or {}
    role = (body.get("role") or "").strip()
    contrasena = body.get("contrasena") or ""
    if len(contrasena) < 4:
        raise InvalidPayload("La contraseña debe tener al menos 4 caracteres.")

    if role == "Visitante":
        doc = (body.get("docIdentidad") or "").strip()
        nombres = (body.get("nombres") or "").strip()
        apellidos = (body.get("apellidos") or "").strip()
        if not (doc and nombres and apellidos):
            raise InvalidPayload("Documento, nombres y apellidos son obligatorios.")
        accesibilidad = _clean_list(body.get("accesibilidad"))

        with db.transaction() as conn:
            with conn.cursor() as cur:
                cur.execute(
                    """
                    BEGIN
                      registrar_visitante(
                        p_docIdentidad  => :docIdentidad,
                        p_nombres       => :nombres,
                        p_apellidos     => :apellidos,
                        p_tlfEmergencia => :tlfEmergencia,
                        p_gSanguineo    => :gSanguineo,
                        p_paisOrigen    => :paisOrigen,
                        p_idiomaNativo  => :idiomaNativo,
                        p_contrasena    => :contrasena
                      );
                    END;
                    """,
                    {
                        "docIdentidad": doc,
                        "nombres": nombres,
                        "apellidos": apellidos,
                        "tlfEmergencia": (body.get("tlfEmergencia") or "").strip() or None,
                        "gSanguineo": (body.get("gSanguineo") or "O+").strip(),
                        "paisOrigen": (body.get("paisOrigen") or "Venezuela").strip(),
                        "idiomaNativo": (body.get("idiomaNativo") or "Espanol").strip(),
                        "contrasena": contrasena,
                    },
                )
                for val in accesibilidad:
                    cur.execute("BEGIN agregar_accesibilidad(:doc, :val); END;", {"doc": doc, "val": val})
                cur.execute("SELECT idUsuario FROM Visitante WHERE docIdentidad = :doc", {"doc": doc})
                id_u = int(cur.fetchone()[0])
        actor = _build_actor_payload("Visitante", {"docIdentidad": doc, "nombres": nombres, "apellidos": apellidos, "idUsuario": id_u})
        return jsonify({"message": "Cuenta de visitante registrada correctamente.", "actor": actor})

    if role == "Guia":
        cod_lic = (body.get("codLicencia") or "").strip()
        nro_reg = (body.get("nroRegistro") or "").strip()
        acreditacion = (body.get("acreditacion") or "").strip()
        zona = (body.get("zona") or "").strip()
        if not (cod_lic and nro_reg and acreditacion and zona):
            raise InvalidPayload("Licencia, registro turístico, acreditación y zona son obligatorios.")
        anos = parse_int(body.get("anosTrayectoria"), "anosTrayectoria", required=True)
        tarifa = parse_float(body.get("tarifa"), "tarifa", required=True)
        especialidades = _clean_list(body.get("especialidades"))
        idiomas = _clean_list(body.get("idiomas"))

        with db.transaction() as conn:
            with conn.cursor() as cur:
                cur.execute(
                    """
                    BEGIN
                      registrar_guia(
                        p_codLicencia     => :codLicencia,
                        p_nroRegistro     => :nroRegistro,
                        p_acreditacion    => :acreditacion,
                        p_anosTrayectoria => :anosTrayectoria,
                        p_tarifa          => :tarifa,
                        p_zona            => :zona,
                        p_contrasena      => :contrasena
                      );
                    END;
                    """,
                    {
                        "codLicencia": cod_lic,
                        "nroRegistro": nro_reg,
                        "acreditacion": acreditacion,
                        "anosTrayectoria": anos,
                        "tarifa": tarifa,
                        "zona": zona,
                        "contrasena": contrasena,
                    },
                )
                for esp in especialidades:
                    cur.execute(
                        "BEGIN agregar_especialidad(:lic, :reg, :val); END;",
                        {"lic": cod_lic, "reg": nro_reg, "val": esp},
                    )
                for idi in idiomas:
                    cur.execute(
                        "BEGIN agregar_idioma(:lic, :reg, :val); END;",
                        {"lic": cod_lic, "reg": nro_reg, "val": idi},
                    )
                cur.execute(
                    "SELECT idUsuario FROM Guia WHERE codLicencia = :lic AND nroRegistro = :reg",
                    {"lic": cod_lic, "reg": nro_reg},
                )
                id_u = int(cur.fetchone()[0])
        actor = _build_actor_payload("Guia", {"codLicencia": cod_lic, "nroRegistro": nro_reg, "idUsuario": id_u})
        return jsonify({"message": "Cuenta de guía registrada correctamente.", "actor": actor})

    if role == "Comercio":
        rif_j = (body.get("rifJ") or "").strip()
        razon = (body.get("razonSocial") or "").strip()
        categoria = (body.get("categoria") or "").strip()
        horario = (body.get("horario") or "").strip()
        nro_san = (body.get("nroPSanitario") or "").strip()
        cuenta = (body.get("cuentaBancariaI") or body.get("cuentaBancaria") or "").strip()
        aforo = parse_int(body.get("aforo"), "aforo", required=True)
        if not (rif_j and razon and categoria and horario and nro_san and cuenta):
            raise InvalidPayload("Todos los campos del comercio son obligatorios.")

        with db.transaction() as conn:
            with conn.cursor() as cur:
                cur.execute(
                    """
                    BEGIN
                      registrar_comercio(
                        p_rifJ           => :rifJ,
                        p_razonSocial    => :razonSocial,
                        p_categoria      => :categoria,
                        p_horario        => :horario,
                        p_aforo          => :aforo,
                        p_nroPSanitario  => :nroPSanitario,
                        p_cuentaBancaria => :cuentaBancaria,
                        p_contrasena     => :contrasena
                      );
                    END;
                    """,
                    {
                        "rifJ": rif_j,
                        "razonSocial": razon,
                        "categoria": categoria,
                        "horario": horario,
                        "aforo": aforo,
                        "nroPSanitario": nro_san,
                        "cuentaBancaria": cuenta,
                        "contrasena": contrasena,
                    },
                )
                cur.execute("SELECT idUsuario FROM Comercio WHERE rifJ = :rif", {"rif": rif_j})
                id_u = int(cur.fetchone()[0])
        actor = _build_actor_payload("Comercio", {"rifJ": rif_j, "razonSocial": razon, "idUsuario": id_u})
        return jsonify({"message": "Comercio registrado correctamente.", "actor": actor})

    if role == "Institucion":
        rif_i = (body.get("rifI") or "").strip()
        denom = (body.get("denomOf") or "").strip()
        nivel = (body.get("nivelTerritorial") or "").strip()
        decreto = (body.get("decretoAP") or "").strip()
        func = (body.get("nomFuncionario") or "").strip()
        if not (rif_i and denom and nivel and decreto and func):
            raise InvalidPayload("Todos los campos de la institución son obligatorios.")

        with db.transaction() as conn:
            with conn.cursor() as cur:
                cur.execute(
                    """
                    BEGIN
                      registrar_institucion(
                        p_rifI             => :rifI,
                        p_denomOf          => :denomOf,
                        p_nivelTerritorial => :nivelTerritorial,
                        p_decretoAP        => :decretoAP,
                        p_contrasena       => :contrasena,
                        p_nomFuncionario   => :nomFuncionario
                      );
                    END;
                    """,
                    {
                        "rifI": rif_i,
                        "denomOf": denom,
                        "nivelTerritorial": nivel,
                        "decretoAP": decreto,
                        "contrasena": contrasena,
                        "nomFuncionario": func,
                    },
                )
                cur.execute("SELECT idUsuario FROM Institucion WHERE rifI = :rif", {"rif": rif_i})
                id_u = int(cur.fetchone()[0])
        actor = _build_actor_payload("Institucion", {"rifI": rif_i, "denomOf": denom, "idUsuario": id_u})
        return jsonify({"message": "Institución registrada correctamente.", "actor": actor})

    raise InvalidPayload("Tipo de actor no soportado.")


# =====================================================================
# PERFIL, SEGURIDAD, REPUTACION E INSIGNIAS (RF-33, RF-36, RF-39, RF-47)
# =====================================================================

@bp.get("/perfil")
def get_perfil():
    role = (request.args.get("role") or "").strip()
    id_usuario = parse_int(request.args.get("idUsuario"), "idUsuario", required=True)

    if role == "Visitante":
        rows = db.query(
            """
            SELECT docIdentidad AS "docIdentidad", nombres AS "nombres", apellidos AS "apellidos",
                   tlfEmergencia AS "tlfEmergencia", gSanguineo AS "gSanguineo",
                   paisOrigen AS "paisOrigen", idiomaNativo AS "idiomaNativo", idUsuario AS "idUsuario"
            FROM Visitante WHERE idUsuario = :idUsuario
            """,
            {"idUsuario": id_usuario},
        )
        if not rows:
            return jsonify({"statusCode": 404, "message": "Visitante no encontrado."}), 404
        perfil = rows[0]
        doc = perfil["docIdentidad"]
        acc = db.query('SELECT valor AS "valor" FROM eAccesibilidad WHERE docIdentidad = :doc ORDER BY valor', {"doc": doc})
        perfil["accesibilidad"] = [a["valor"] for a in acc]

        comp = db.query(
            """
            SELECT COUNT(*) AS "rutasCompletadas",
                   TO_CHAR(MIN(fechaFin), 'DD/MM/YYYY') AS "primeraFecha",
                   TO_CHAR(MAX(fechaFin), 'DD/MM/YYYY') AS "ultimaFecha"
            FROM Recorrido
            WHERE docIdentidadVis = :doc AND completado = 'S'
            """,
            {"doc": doc},
        )[0]
        hitos_vis = db.query('SELECT COUNT(*) AS "total" FROM pasaPor WHERE docIdentidad = :doc', {"doc": doc})[0]["total"]
        rutas_comp = int(comp["rutasCompletadas"] or 0)

        insignias = [
            {
                "codigo": "PRIMER_RECORRIDO",
                "nombre": "Primer recorrido",
                "meta": "Completa 1 ruta verificada",
                "desbloqueada": rutas_comp >= 1,
                "fecha": comp["primeraFecha"],
            },
            {
                "codigo": "EXPLORADOR",
                "nombre": "Explorador",
                "meta": "Completa 3 rutas verificadas",
                "desbloqueada": rutas_comp >= 3,
                "fecha": comp["ultimaFecha"] if rutas_comp >= 3 else None,
            },
            {
                "codigo": "VIAJERO_PATRIMONIAL",
                "nombre": "Viajero patrimonial",
                "meta": "Visita 3 hitos verificados",
                "desbloqueada": int(hitos_vis or 0) >= 3,
                "fecha": comp["ultimaFecha"] if int(hitos_vis or 0) >= 3 else None,
            },
            {
                "codigo": "CAMINANTE",
                "nombre": "Caminante",
                "meta": "Completa 15 rutas verificadas",
                "desbloqueada": rutas_comp >= 15,
                "fecha": comp["ultimaFecha"] if rutas_comp >= 15 else None,
            },
        ]

        historial = db.query(
            """
            SELECT 'Credencial' AS "tipo", TO_CHAR(fecha, 'YYYY-MM-DD') AS "fecha",
                   codCredencial || ' (' || estado || ')' AS "detalle"
            FROM CredencialAcceso WHERE docIdentidad = :doc
            UNION ALL
            SELECT 'Canje de experiencia', TO_CHAR(fechaActivacion, 'YYYY-MM-DD'), titulo
            FROM canjea WHERE docIdentidad = :doc
            UNION ALL
            SELECT 'Evaluación', TO_CHAR(fechaEmision, 'YYYY-MM-DD'),
                   '#' || codResena || ' · ' || COALESCE(nombreR, nombreH) || ' (' || calificacion || '/5)'
            FROM Evaluacion WHERE docIdentidad = :doc
            ORDER BY 2 DESC
            """,
            {"doc": doc},
        )
        reputacion = {
            "rutasCompletadas": rutas_comp,
            "hitosVisitados": int(hitos_vis or 0),
            "insignias": insignias,
        }
        return jsonify({"role": role, "perfil": perfil, "reputacion": reputacion, "historial": historial})

    if role == "Guia":
        rows = db.query(
            """
            SELECT codLicencia AS "codLicencia", nroRegistro AS "nroRegistro",
                   acreditacion AS "acreditacion", anosTrayectoria AS "anosTrayectoria",
                   tarifa AS "tarifa", zona AS "zona", idUsuario AS "idUsuario"
            FROM Guia WHERE idUsuario = :idUsuario
            """,
            {"idUsuario": id_usuario},
        )
        if not rows:
            return jsonify({"statusCode": 404, "message": "Guía no encontrado."}), 404
        perfil = rows[0]
        key = {"lic": perfil["codLicencia"], "reg": perfil["nroRegistro"]}
        perfil["especialidades"] = [
            e["valor"]
            for e in db.query(
                'SELECT valor AS "valor" FROM especialidades WHERE codLicencia = :lic AND nroRegistro = :reg ORDER BY valor',
                key,
            )
        ]
        perfil["idiomas"] = [
            i["valor"]
            for i in db.query(
                'SELECT valor AS "valor" FROM idiomas WHERE codLicencia = :lic AND nroRegistro = :reg ORDER BY valor',
                key,
            )
        ]
        stats = db.query(
            """
            SELECT COUNT(DISTINCT a.nombreR || '|' || a.nombreM || '|' || a.nombreE) AS "rutasAdscritas",
                   ROUND(AVG(ev.calificacion), 2) AS "calificacionPromedio",
                   COUNT(ev.codResena) AS "totalEvaluaciones"
            FROM Guia g
            LEFT JOIN Adscribe a ON a.codLicencia = g.codLicencia AND a.nroRegistro = g.nroRegistro
            LEFT JOIN Evaluacion ev ON ev.nombreR = a.nombreR AND ev.nombreM = a.nombreM AND ev.nombreE = a.nombreE
            WHERE g.codLicencia = :lic AND g.nroRegistro = :reg
            """,
            key,
        )[0]
        return jsonify({"role": role, "perfil": perfil, "reputacion": stats, "historial": []})

    if role == "Comercio":
        rows = db.query(
            """
            SELECT rifJ AS "rifJ", razonSocial AS "razonSocial", categoria AS "categoria",
                   horario AS "horario", aforo AS "aforo", nroPSanitario AS "nroPSanitario",
                   cuentaBancariaI AS "cuentaBancariaI", idUsuario AS "idUsuario"
            FROM Comercio WHERE idUsuario = :idUsuario
            """,
            {"idUsuario": id_usuario},
        )
        if not rows:
            return jsonify({"statusCode": 404, "message": "Comercio no encontrado."}), 404
        perfil = rows[0]
        stats = db.query(
            """
            SELECT (SELECT COUNT(*) FROM Experiencia WHERE rifJ = :rif) AS "experienciasCreadas",
                   (SELECT COUNT(*) FROM CredencialAcceso WHERE rifJ = :rif AND estado = 'canjeado') AS "credencialesValidadas"
            FROM DUAL
            """,
            {"rif": perfil["rifJ"]},
        )[0]
        return jsonify({"role": role, "perfil": perfil, "reputacion": stats, "historial": []})

    if role == "Institucion":
        rows = db.query(
            """
            SELECT rifI AS "rifI", denomOf AS "denomOf", nivelTerritorial AS "nivelTerritorial",
                   decretoAP AS "decretoAP", nomFuncionario AS "nomFuncionario", idUsuario AS "idUsuario"
            FROM Institucion WHERE idUsuario = :idUsuario
            """,
            {"idUsuario": id_usuario},
        )
        if not rows:
            return jsonify({"statusCode": 404, "message": "Institución no encontrada."}), 404
        perfil = rows[0]
        stats = db.query(
            """
            SELECT (SELECT COUNT(*) FROM Incidencia WHERE rifIVerifica = :rif) AS "verificadas",
                   (SELECT COUNT(*) FROM Incidencia WHERE rifICierra = :rif) AS "cerradas"
            FROM DUAL
            """,
            {"rif": perfil["rifI"]},
        )[0]
        return jsonify({"role": role, "perfil": perfil, "reputacion": stats, "historial": []})

    raise InvalidPayload("Rol de perfil inválido.")


@bp.put("/perfil")
def update_perfil():
    body = request.get_json(force=True) or {}
    role = (body.get("role") or "").strip()

    if role == "Visitante":
        doc = (body.get("docIdentidad") or "").strip()
        accesibilidad = _clean_list(body.get("accesibilidad")) if "accesibilidad" in body else None
        with db.transaction() as conn:
            with conn.cursor() as cur:
                cur.execute(
                    """
                    BEGIN
                      actualizar_visitante(
                        p_docIdentidad  => :docIdentidad,
                        p_nombres       => :nombres,
                        p_apellidos     => :apellidos,
                        p_tlfEmergencia => :tlfEmergencia,
                        p_gSanguineo    => :gSanguineo,
                        p_paisOrigen    => :paisOrigen,
                        p_idiomaNativo  => :idiomaNativo
                      );
                    END;
                    """,
                    {
                        "docIdentidad": doc,
                        "nombres": (body.get("nombres") or "").strip(),
                        "apellidos": (body.get("apellidos") or "").strip(),
                        "tlfEmergencia": (body.get("tlfEmergencia") or "").strip() or None,
                        "gSanguineo": (body.get("gSanguineo") or "O+").strip(),
                        "paisOrigen": (body.get("paisOrigen") or "Venezuela").strip(),
                        "idiomaNativo": (body.get("idiomaNativo") or "Espanol").strip(),
                    },
                )
                if accesibilidad is not None:
                    cur.execute("DELETE FROM eAccesibilidad WHERE docIdentidad = :doc", {"doc": doc})
                    for val in accesibilidad:
                        cur.execute("BEGIN agregar_accesibilidad(:doc, :val); END;", {"doc": doc, "val": val})
        return jsonify({"message": "Datos de visitante actualizados correctamente."})

    if role == "Guia":
        cod_lic = (body.get("codLicencia") or "").strip()
        nro_reg = (body.get("nroRegistro") or "").strip()
        especialidades = _clean_list(body.get("especialidades")) if "especialidades" in body else None
        idiomas = _clean_list(body.get("idiomas")) if "idiomas" in body else None
        with db.transaction() as conn:
            with conn.cursor() as cur:
                cur.execute(
                    """
                    BEGIN
                      actualizar_guia(
                        p_codLicencia     => :codLicencia,
                        p_nroRegistro     => :nroRegistro,
                        p_acreditacion    => :acreditacion,
                        p_anosTrayectoria => :anosTrayectoria,
                        p_tarifa          => :tarifa,
                        p_zona            => :zona
                      );
                    END;
                    """,
                    {
                        "codLicencia": cod_lic,
                        "nroRegistro": nro_reg,
                        "acreditacion": (body.get("acreditacion") or "").strip(),
                        "anosTrayectoria": parse_int(body.get("anosTrayectoria"), "anosTrayectoria", required=True),
                        "tarifa": parse_float(body.get("tarifa"), "tarifa", required=True),
                        "zona": (body.get("zona") or "").strip(),
                    },
                )
                if especialidades is not None:
                    cur.execute(
                        "DELETE FROM especialidades WHERE codLicencia = :lic AND nroRegistro = :reg",
                        {"lic": cod_lic, "reg": nro_reg},
                    )
                    for val in especialidades:
                        cur.execute("BEGIN agregar_especialidad(:lic, :reg, :val); END;", {"lic": cod_lic, "reg": nro_reg, "val": val})
                if idiomas is not None:
                    cur.execute(
                        "DELETE FROM idiomas WHERE codLicencia = :lic AND nroRegistro = :reg",
                        {"lic": cod_lic, "reg": nro_reg},
                    )
                    for val in idiomas:
                        cur.execute("BEGIN agregar_idioma(:lic, :reg, :val); END;", {"lic": cod_lic, "reg": nro_reg, "val": val})
        return jsonify({"message": "Datos de guía actualizados correctamente."})

    if role == "Comercio":
        db.execute(
            """
            BEGIN
              actualizar_comercio(
                p_rifJ            => :rifJ,
                p_razonSocial     => :razonSocial,
                p_categoria       => :categoria,
                p_horario         => :horario,
                p_aforo           => :aforo,
                p_nroPSanitario   => :nroPSanitario,
                p_cuentaBancariaI => :cuentaBancariaI
              );
            END;
            """,
            {
                "rifJ": (body.get("rifJ") or "").strip(),
                "razonSocial": (body.get("razonSocial") or "").strip(),
                "categoria": (body.get("categoria") or "").strip(),
                "horario": (body.get("horario") or "").strip(),
                "aforo": parse_int(body.get("aforo"), "aforo", required=True),
                "nroPSanitario": (body.get("nroPSanitario") or "").strip(),
                "cuentaBancariaI": (body.get("cuentaBancariaI") or "").strip(),
            },
        )
        return jsonify({"message": "Datos de comercio actualizados correctamente."})

    if role == "Institucion":
        db.execute(
            """
            BEGIN
              actualizar_institucion(
                p_rifI             => :rifI,
                p_denomOf          => :denomOf,
                p_nivelTerritorial => :nivelTerritorial,
                p_nomFuncionario   => :nomFuncionario,
                p_decretoAP        => :decretoAP
              );
            END;
            """,
            {
                "rifI": (body.get("rifI") or "").strip(),
                "denomOf": (body.get("denomOf") or "").strip(),
                "nivelTerritorial": (body.get("nivelTerritorial") or "").strip(),
                "nomFuncionario": (body.get("nomFuncionario") or "").strip(),
                "decretoAP": (body.get("decretoAP") or "").strip(),
            },
        )
        return jsonify({"message": "Datos de institución actualizados correctamente."})

    raise InvalidPayload("Rol inválido para actualizar.")


@bp.patch("/perfil/contrasena")
def update_contrasena():
    body = request.get_json(force=True) or {}
    id_u = parse_int(body.get("idUsuario"), "idUsuario", required=True)
    actual = body.get("contrasenaActual") or ""
    nueva = body.get("contrasenaNueva") or ""
    if len(nueva) < 4:
        raise InvalidPayload("La nueva contraseña debe tener al menos 4 caracteres.")
    db.execute(
        "BEGIN cambiar_contrasena(:idUsuario, :actual, :nueva); END;",
        {"idUsuario": id_u, "actual": actual, "nueva": nueva},
    )
    return jsonify({"message": "Contraseña actualizada correctamente."})


@bp.delete("/perfil")
def dar_baja_cuenta():
    id_u = parse_int(request.args.get("idUsuario"), "idUsuario", required=True)
    with db.transaction() as conn:
        with conn.cursor() as cur:
            cur.execute("SELECT COUNT(*) FROM Usuario WHERE id = :id", {"id": id_u})
            if cur.fetchone()[0] == 0:
                return jsonify({"statusCode": 404, "message": "Usuario no encontrado."}), 404

            cur.execute(
                """
                SELECT
                    (SELECT COUNT(*) FROM Incidencia i
                      WHERE i.idUsuario = :id
                         OR i.rifICierra IN (SELECT rifI FROM Institucion WHERE idUsuario = :id)
                         OR i.rifIVerifica IN (SELECT rifI FROM Institucion WHERE idUsuario = :id))
                  + (SELECT COUNT(*) FROM Recorrido r
                      WHERE r.docIdentidadVis IN (SELECT docIdentidad FROM Visitante WHERE idUsuario = :id))
                  + (SELECT COUNT(*) FROM RutaDinamica rd
                      WHERE rd.docIdentidadVis IN (SELECT docIdentidad FROM Visitante WHERE idUsuario = :id))
                  + (SELECT COUNT(*) FROM canjea ca
                      WHERE ca.docIdentidad IN (SELECT docIdentidad FROM Visitante WHERE idUsuario = :id))
                  + (SELECT COUNT(*) FROM Evaluacion ev
                      WHERE ev.docIdentidad IN (SELECT docIdentidad FROM Visitante WHERE idUsuario = :id))
                  + (SELECT COUNT(*) FROM pasaPor pp
                      WHERE pp.docIdentidad IN (SELECT docIdentidad FROM Visitante WHERE idUsuario = :id))
                  + (SELECT COUNT(*) FROM Adscribe ad
                      WHERE (ad.codLicencia, ad.nroRegistro) IN (SELECT codLicencia, nroRegistro FROM Guia WHERE idUsuario = :id))
                  + (SELECT COUNT(*) FROM Experiencia ex
                      WHERE (ex.codLicencia, ex.nroRegistro) IN (SELECT codLicencia, nroRegistro FROM Guia WHERE idUsuario = :id)
                         OR ex.rifJ IN (SELECT rifJ FROM Comercio WHERE idUsuario = :id))
                  + (SELECT COUNT(*) FROM CredencialAcceso cr
                      WHERE cr.docIdentidad IN (SELECT docIdentidad FROM Visitante WHERE idUsuario = :id)
                         OR (cr.codLicencia, cr.nroRegistro) IN (SELECT codLicencia, nroRegistro FROM Guia WHERE idUsuario = :id)
                         OR cr.rifJ IN (SELECT rifJ FROM Comercio WHERE idUsuario = :id))
                FROM DUAL
                """,
                {"id": id_u},
            )
            hist = int(cur.fetchone()[0] or 0)
            if hist > 0:
                return jsonify(
                    {
                        "statusCode": 409,
                        "message": "RF-39: No se puede eliminar la cuenta porque posee historial operativo (recorridos, incidencias, experiencias, credenciales o evaluaciones).",
                    }
                ), 409

            cur.execute("DELETE FROM Visitante WHERE idUsuario = :id", {"id": id_u})
            cur.execute("DELETE FROM Guia WHERE idUsuario = :id", {"id": id_u})
            cur.execute("DELETE FROM Comercio WHERE idUsuario = :id", {"id": id_u})
            cur.execute("DELETE FROM Institucion WHERE idUsuario = :id", {"id": id_u})
            cur.execute("DELETE FROM Usuario WHERE id = :id", {"id": id_u})

    return jsonify({"message": "Cuenta dada de baja correctamente."})


# =====================================================================
# CONTRATACION DE GUIAS (RF-33, RF-45)
# =====================================================================

@bp.get("/guias/buscar")
def buscar_guias_web():
    zona = (request.args.get("zona") or "").strip()
    idioma = (request.args.get("idioma") or "").strip()
    especialidad = (request.args.get("especialidad") or "").strip()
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
            "EXISTS (SELECT 1 FROM idiomas i WHERE i.codLicencia = g.codLicencia AND i.nroRegistro = g.nroRegistro AND LOWER(i.valor) LIKE :idioma)"
        )
        binds["idioma"] = f"%{idioma.lower()}%"
    if especialidad:
        conds.append(
            "EXISTS (SELECT 1 FROM especialidades e WHERE e.codLicencia = g.codLicencia AND e.nroRegistro = g.nroRegistro AND LOWER(e.valor) LIKE :esp)"
        )
        binds["esp"] = f"%{especialidad.lower()}%"

    where = f"WHERE {' AND '.join(conds)}" if conds else ""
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
                FROM especialidades e WHERE e.codLicencia = g.codLicencia AND e.nroRegistro = g.nroRegistro) AS "especialidades",
               (SELECT LISTAGG(i.valor, ', ') WITHIN GROUP (ORDER BY i.valor)
                FROM idiomas i WHERE i.codLicencia = g.codLicencia AND i.nroRegistro = g.nroRegistro) AS "idiomas",
               (SELECT LISTAGG(a.nombreR, ', ') WITHIN GROUP (ORDER BY a.nombreR)
                FROM Adscribe a WHERE a.codLicencia = g.codLicencia AND a.nroRegistro = g.nroRegistro) AS "rutasAdscritas",
               (SELECT ROUND(AVG(ev.calificacion), 2)
                FROM Adscribe a2
                JOIN Evaluacion ev ON ev.nombreR = a2.nombreR AND ev.nombreM = a2.nombreM AND ev.nombreE = a2.nombreE
                WHERE a2.codLicencia = g.codLicencia AND a2.nroRegistro = g.nroRegistro) AS "calificacionPromedio"
        FROM Guia g
        {where}
        ORDER BY g.tarifa ASC, g.anosTrayectoria DESC
        """,
        binds,
    )
    return jsonify(rows)


@bp.post("/guias/contratar")
def contratar_guia():
    body = request.get_json(force=True) or {}
    doc = (body.get("docIdentidad") or "").strip()
    cod_lic = (body.get("codLicencia") or "").strip()
    nro_reg = (body.get("nroRegistro") or "").strip()
    fecha = parse_date(body.get("fecha"), "fecha", required=True)
    hora = (body.get("hora") or "09:00").strip()
    horas = parse_int(body.get("horas"), "horas", default=2)
    benef = parse_int(body.get("cantBeneficiarios"), "cantBeneficiarios", default=1)
    if horas <= 0 or benef <= 0:
        raise InvalidPayload("Horas y beneficiarios deben ser mayores a 0.")

    guias = db.query(
        'SELECT tarifa AS "tarifa" FROM Guia WHERE codLicencia = :lic AND nroRegistro = :reg',
        {"lic": cod_lic, "reg": nro_reg},
    )
    if not guias:
        return jsonify({"statusCode": 404, "message": "Guía no encontrado."}), 404

    monto = round(float(guias[0]["tarifa"]) * horas * benef, 2)
    cod_cred = f"GUIA-{uuid.uuid4().hex[:8].upper()}"

    db.execute(
        """
        BEGIN
          emitir_credencial(
            p_codCredencial     => :codCredencial,
            p_fecha             => :fecha,
            p_hora              => :hora,
            p_monto             => :monto,
            p_cantBeneficiarios => :cantBeneficiarios,
            p_docIdentidad      => :docIdentidad,
            p_codLicencia       => :codLicencia,
            p_nroRegistro       => :nroRegistro,
            p_rifJ              => NULL,
            p_nombreH           => :nombreH,
            p_nombreP           => :nombreP,
            p_nombreMH          => :nombreMH,
            p_nombreEH          => :nombreEH
          );
        END;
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
            "nombreH": body.get("nombreH") or None,
            "nombreP": body.get("nombreP") or None,
            "nombreMH": body.get("nombreMH") or None,
            "nombreEH": body.get("nombreEH") or None,
        },
    )
    return jsonify(
        {
            "message": f"Contratación confirmada. Se emitió la credencial {cod_cred}.",
            "codCredencial": cod_cred,
            "monto": monto,
        }
    )


# =====================================================================
# EXPERIENCIAS PROMOCIONALES (RF-30, RF-35, RF-37, RF-39, RF-46)
# =====================================================================

@bp.get("/experiencias")
def listar_experiencias():
    solo_vigentes = request.args.get("soloVigentes") == "S"
    nombre_r = (request.args.get("nombreR") or "").strip()
    search = (request.args.get("search") or "").strip()

    conds = []
    binds = {}
    if solo_vigentes:
        conds.append("TRUNC(SYSDATE) BETWEEN TRUNC(ex.fechaActivacion) AND TRUNC(ex.fechaVencimiento)")
    if nombre_r:
        conds.append("ex.nombreR = :nombreR")
        binds["nombreR"] = nombre_r
    if search:
        conds.append(
            "(LOWER(ex.titulo) LIKE :q OR LOWER(ex.codPromocional) LIKE :q OR LOWER(ex.nombreR) LIKE :q OR LOWER(c.razonSocial) LIKE :q)"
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
               (SELECT COUNT(*) FROM canjea ca
                 WHERE ca.titulo = ex.titulo AND ca.fechaActivacion = ex.fechaActivacion) AS "cuposUsados",
               ex.codPromocional AS "codPromocional",
               ex.codLicencia AS "codLicencia",
               ex.nroRegistro AS "nroRegistro",
               ex.rifJ AS "rifJ",
               c.razonSocial AS "comercio",
               ex.nombreR AS "nombreR",
               ex.nombreM AS "nombreM",
               ex.nombreE AS "nombreE",
               CASE WHEN TRUNC(SYSDATE) BETWEEN TRUNC(ex.fechaActivacion) AND TRUNC(ex.fechaVencimiento)
                    THEN 'S' ELSE 'N' END AS "vigente",
               (SELECT LISTAGG(inc.nombreH, ', ') WITHIN GROUP (ORDER BY inc.nombreH)
                FROM incluye inc
                WHERE inc.titulo = ex.titulo AND inc.fechaActivacion = ex.fechaActivacion) AS "hitosIncluidos"
        FROM Experiencia ex
        JOIN Comercio c ON c.rifJ = ex.rifJ
        {where}
        ORDER BY ex.fechaVencimiento DESC, ex.titulo ASC
        """,
        binds,
    )
    for r in rows:
        r["cupoRestante"] = max(0, int(r["cupoMaxParticipantes"]) - int(r["cuposUsados"] or 0))
    return jsonify(rows)


@bp.get("/experiencias/validar-codigo")
def validar_codigo_promo():
    codigo = (request.args.get("codigo") or "").strip()
    if not codigo:
        raise InvalidPayload("Debe indicar un código promocional.")

    rows = db.query(
        """
        SELECT ex.titulo AS "titulo",
               TO_CHAR(ex.fechaActivacion, 'YYYY-MM-DD') AS "fechaActivacion",
               TO_CHAR(ex.fechaVencimiento, 'YYYY-MM-DD') AS "fechaVencimiento",
               ex.precioTotal AS "precioTotal",
               ex.descuento AS "descuento",
               ROUND(ex.precioTotal * (1 - ex.descuento / 100), 2) AS "precioFinal",
               ex.cupoMaxParticipantes AS "cupoMaxParticipantes",
               (SELECT COUNT(*) FROM canjea ca
                 WHERE ca.titulo = ex.titulo AND ca.fechaActivacion = ex.fechaActivacion) AS "cuposUsados",
               CASE WHEN TRUNC(SYSDATE) BETWEEN TRUNC(ex.fechaActivacion) AND TRUNC(ex.fechaVencimiento)
                    THEN 'S' ELSE 'N' END AS "vigente"
        FROM Experiencia ex
        WHERE UPPER(ex.codPromocional) = UPPER(:codigo)
        """,
        {"codigo": codigo},
    )
    if not rows:
        return jsonify({"valido": False, "message": "Código promocional no encontrado."}), 404
    exp = rows[0]
    restante = max(0, int(exp["cupoMaxParticipantes"]) - int(exp["cuposUsados"] or 0))
    exp["cupoRestante"] = restante
    exp["valido"] = exp["vigente"] == "S" and restante > 0
    return jsonify(exp)


@bp.post("/experiencias")
def create_experiencia():
    body = request.get_json(force=True) or {}
    titulo = (body.get("titulo") or "").strip()
    f_act = parse_date(body.get("fechaActivacion"), "fechaActivacion", required=True)
    f_ven = parse_date(body.get("fechaVencimiento"), "fechaVencimiento", required=True)
    hitos = body.get("hitos") or []

    with db.transaction() as conn:
        with conn.cursor() as cur:
            cur.execute(
                """
                BEGIN
                  crear_experiencia(
                    p_titulo               => :titulo,
                    p_fechaActivacion      => :fechaActivacion,
                    p_descripcion          => :descripcion,
                    p_fechaVencimiento     => :fechaVencimiento,
                    p_precioTotal          => :precioTotal,
                    p_descuento            => :descuento,
                    p_cupoMaxParticipantes => :cupoMaxParticipantes,
                    p_codPromocional       => :codPromocional,
                    p_codLicencia          => :codLicencia,
                    p_nroRegistro          => :nroRegistro,
                    p_rifJ                 => :rifJ,
                    p_nombreR              => :nombreR,
                    p_nombreM              => :nombreM,
                    p_nombreE              => :nombreE
                  );
                END;
                """,
                {
                    "titulo": titulo,
                    "fechaActivacion": f_act,
                    "descripcion": (body.get("descripcion") or "").strip() or None,
                    "fechaVencimiento": f_ven,
                    "precioTotal": parse_float(body.get("precioTotal"), "precioTotal", required=True),
                    "descuento": parse_float(body.get("descuento"), "descuento", required=True),
                    "cupoMaxParticipantes": parse_int(body.get("cupoMaxParticipantes"), "cupoMaxParticipantes", required=True),
                    "codPromocional": (body.get("codPromocional") or "").strip(),
                    "codLicencia": (body.get("codLicencia") or "").strip(),
                    "nroRegistro": (body.get("nroRegistro") or "").strip(),
                    "rifJ": (body.get("rifJ") or "").strip(),
                    "nombreR": (body.get("nombreR") or "").strip(),
                    "nombreM": (body.get("nombreM") or "").strip(),
                    "nombreE": (body.get("nombreE") or "").strip(),
                },
            )
            for h in hitos:
                if not isinstance(h, dict):
                    continue
                cur.execute(
                    """
                    BEGIN
                      INSERT INTO incluye (titulo, fechaActivacion, nombreH, nombreP, nombreMH, nombreEH)
                      VALUES (:titulo, :fechaActivacion, :nombreH, :nombreP, :nombreMH, :nombreEH);
                    EXCEPTION WHEN DUP_VAL_ON_INDEX THEN NULL;
                    END;
                    """,
                    {
                        "titulo": titulo,
                        "fechaActivacion": f_act,
                        "nombreH": h.get("nombreH"),
                        "nombreP": h.get("nombreP"),
                        "nombreMH": h.get("nombreMH") or h.get("nombreM"),
                        "nombreEH": h.get("nombreEH") or h.get("nombreE"),
                    },
                )
    return jsonify({"message": "Experiencia promocional creada correctamente."})


@bp.put("/experiencias")
def update_experiencia():
    body = request.get_json(force=True) or {}
    db.execute(
        """
        BEGIN
          editar_experiencia(
            p_titulo               => :titulo,
            p_fechaActivacion      => :fechaActivacion,
            p_descripcion          => :descripcion,
            p_fechaVencimiento     => :fechaVencimiento,
            p_precioTotal          => :precioTotal,
            p_descuento            => :descuento,
            p_cupoMaxParticipantes => :cupoMaxParticipantes,
            p_codPromocional       => :codPromocional
          );
        END;
        """,
        {
            "titulo": (body.get("titulo") or "").strip(),
            "fechaActivacion": parse_date(body.get("fechaActivacion"), "fechaActivacion", required=True),
            "descripcion": (body.get("descripcion") or "").strip() or None,
            "fechaVencimiento": parse_date(body.get("fechaVencimiento"), "fechaVencimiento", required=True),
            "precioTotal": parse_float(body.get("precioTotal"), "precioTotal", required=True),
            "descuento": parse_float(body.get("descuento"), "descuento", required=True),
            "cupoMaxParticipantes": parse_int(body.get("cupoMaxParticipantes"), "cupoMaxParticipantes", required=True),
            "codPromocional": (body.get("codPromocional") or "").strip(),
        },
    )
    return jsonify({"message": "Experiencia actualizada correctamente."})


@bp.patch("/experiencias/desactivar")
def deactivate_experiencia():
    body = request.get_json(force=True) or {}
    db.execute(
        "BEGIN desactivar_experiencia(:titulo, :fechaActivacion); END;",
        {
            "titulo": (body.get("titulo") or "").strip(),
            "fechaActivacion": parse_date(body.get("fechaActivacion"), "fechaActivacion", required=True),
        },
    )
    return jsonify({"message": "Experiencia desactivada correctamente."})


@bp.post("/experiencias/retirar-vencidas")
def cleanup_experiencias_vencidas():
    with db.transaction() as conn:
        with conn.cursor() as cur:
            # Solo elimina vencidas sin canjes registrados para respetar FK canjea -> Experiencia
            cur.execute(
                """
                DELETE FROM Experiencia ex
                WHERE ex.fechaVencimiento < TRUNC(SYSDATE)
                  AND NOT EXISTS (
                      SELECT 1 FROM canjea ca
                      WHERE ca.titulo = ex.titulo AND ca.fechaActivacion = ex.fechaActivacion
                  )
                """
            )
            retiradas = cur.rowcount or 0
    return jsonify({"message": f"Se retiraron {retiradas} experiencia(s) vencida(s) sin canjes.", "retiradas": retiradas})


@bp.post("/experiencias/canjear")
def redeem_experiencia():
    body = request.get_json(force=True) or {}
    doc = (body.get("docIdentidad") or "").strip()
    titulo = (body.get("titulo") or "").strip()
    f_act = parse_date(body.get("fechaActivacion"), "fechaActivacion", required=True)
    if not doc or not titulo:
        raise InvalidPayload("Debe indicar visitante y experiencia.")

    db.execute(
        "INSERT INTO canjea (docIdentidad, titulo, fechaActivacion) VALUES (:doc, :titulo, :fAct)",
        {"doc": doc, "titulo": titulo, "fAct": f_act},
    )
    return jsonify({"message": "Experiencia canjeada exitosamente."})


# =====================================================================
# CREDENCIALES DIGITALES DE ACCESO (RF-31, RF-35, RF-37)
# =====================================================================

@bp.get("/credenciales")
def listar_credenciales():
    doc = (request.args.get("docIdentidad") or "").strip()
    rif_j = (request.args.get("rifJ") or "").strip()
    cod_lic = (request.args.get("codLicencia") or "").strip()
    nro_reg = (request.args.get("nroRegistro") or "").strip()
    estado = (request.args.get("estado") or "").strip()

    conds = []
    binds = {}
    if doc:
        conds.append("c.docIdentidad = :doc")
        binds["doc"] = doc
    if rif_j:
        conds.append("c.rifJ = :rifJ")
        binds["rifJ"] = rif_j
    if cod_lic and nro_reg:
        conds.append("c.codLicencia = :lic AND c.nroRegistro = :reg")
        binds["lic"] = cod_lic
        binds["reg"] = nro_reg
    if estado:
        conds.append("c.estado = :estado")
        binds["estado"] = estado

    where = f"WHERE {' AND '.join(conds)}" if conds else ""
    rows = db.query(
        f"""
        SELECT c.codCredencial AS "codCredencial",
               TO_CHAR(c.fecha, 'YYYY-MM-DD') AS "fecha",
               c.hora AS "hora",
               c.monto AS "monto",
               c.estado AS "estado",
               c.cantBeneficiarios AS "cantBeneficiarios",
               c.docIdentidad AS "docIdentidad",
               v.nombres || ' ' || v.apellidos AS "visitante",
               c.codLicencia AS "codLicencia",
               c.nroRegistro AS "nroRegistro",
               c.rifJ AS "rifJ",
               COALESCE(com.razonSocial, CASE WHEN c.codLicencia IS NOT NULL THEN 'Guía ' || c.codLicencia END) AS "validador",
               c.nombreH AS "nombreH",
               c.nombreP AS "nombreP",
               c.nombreMH AS "nombreMH",
               c.nombreEH AS "nombreEH"
        FROM CredencialAcceso c
        JOIN Visitante v ON v.docIdentidad = c.docIdentidad
        LEFT JOIN Comercio com ON com.rifJ = c.rifJ
        {where}
        ORDER BY c.fecha DESC, c.codCredencial DESC
        """,
        binds,
    )
    return jsonify(rows)


@bp.get("/credenciales/validar/<cod_credencial>")
def validar_credencial_web(cod_credencial: str):
    with db.connection() as conn:
        with conn.cursor() as cur:
            autentica = cur.var(oracledb.NUMBER)
            estado = cur.var(oracledb.STRING)
            cur.execute(
                "BEGIN validar_credencial(:cod, :auth, :est); END;",
                {"cod": cod_credencial, "auth": autentica, "est": estado},
            )
            es_valida = int(autentica.getvalue() or 0) == 1
            est_val = estado.getvalue()

    if not es_valida:
        return jsonify({"autentica": False, "estado": None, "message": "Credencial no encontrada."}), 404

    det = db.query(
        """
        SELECT c.codCredencial AS "codCredencial",
               TO_CHAR(c.fecha, 'YYYY-MM-DD') AS "fecha",
               c.hora AS "hora",
               c.monto AS "monto",
               c.estado AS "estado",
               c.cantBeneficiarios AS "cantBeneficiarios",
               v.nombres || ' ' || v.apellidos AS "visitante",
               c.docIdentidad AS "docIdentidad",
               COALESCE(com.razonSocial, 'Guía ' || c.codLicencia || ' (' || c.nroRegistro || ')') AS "validador",
               c.nombreH AS "nombreH", c.nombreP AS "nombreP"
        FROM CredencialAcceso c
        JOIN Visitante v ON v.docIdentidad = c.docIdentidad
        LEFT JOIN Comercio com ON com.rifJ = c.rifJ
        WHERE c.codCredencial = :cod
        """,
        {"cod": cod_credencial},
    )
    return jsonify({"autentica": True, "estado": est_val, "detalle": det[0] if det else None})


@bp.post("/credenciales")
def crear_credencial():
    body = request.get_json(force=True) or {}
    cod = (body.get("codCredencial") or f"CRED-{uuid.uuid4().hex[:8].upper()}").strip()
    tipo_val = body.get("tipoValidador") or ("Guia" if body.get("codLicencia") else "Comercio")

    db.execute(
        """
        BEGIN
          emitir_credencial(
            p_codCredencial     => :codCredencial,
            p_fecha             => :fecha,
            p_hora              => :hora,
            p_monto             => :monto,
            p_cantBeneficiarios => :cantBeneficiarios,
            p_docIdentidad      => :docIdentidad,
            p_codLicencia       => :codLicencia,
            p_nroRegistro       => :nroRegistro,
            p_rifJ              => :rifJ,
            p_nombreH           => :nombreH,
            p_nombreP           => :nombreP,
            p_nombreMH          => :nombreMH,
            p_nombreEH          => :nombreEH
          );
        END;
        """,
        {
            "codCredencial": cod,
            "fecha": parse_date(body.get("fecha"), "fecha", required=True),
            "hora": (body.get("hora") or "").strip(),
            "monto": parse_float(body.get("monto"), "monto", required=True),
            "cantBeneficiarios": parse_int(body.get("cantBeneficiarios"), "cantBeneficiarios", required=True),
            "docIdentidad": (body.get("docIdentidad") or "").strip(),
            "codLicencia": (body.get("codLicencia") or "").strip() if tipo_val == "Guia" else None,
            "nroRegistro": (body.get("nroRegistro") or "").strip() if tipo_val == "Guia" else None,
            "rifJ": (body.get("rifJ") or "").strip() if tipo_val == "Comercio" else None,
            "nombreH": (body.get("nombreH") or "").strip() or None,
            "nombreP": (body.get("nombreP") or "").strip() or None,
            "nombreMH": (body.get("nombreMH") or "").strip() or None,
            "nombreEH": (body.get("nombreEH") or "").strip() or None,
        },
    )
    return jsonify({"message": f"Credencial {cod} emitida correctamente.", "codCredencial": cod})


@bp.patch("/credenciales/<cod_credencial>/canjear")
def canjear_credencial_web(cod_credencial: str):
    db.execute("BEGIN canjear_credencial(:cod); END;", {"cod": cod_credencial})
    return jsonify({"message": f"Credencial {cod_credencial} canjeada correctamente."})


@bp.patch("/credenciales/<cod_credencial>/cancelar")
def cancelar_credencial_web(cod_credencial: str):
    db.execute("BEGIN cancelar_credencial(:cod); END;", {"cod": cod_credencial})
    return jsonify({"message": f"Credencial {cod_credencial} cancelada correctamente."})


# =====================================================================
# EVALUACIONES Y MODERACION (RF-32, RF-34, RF-38, RF-39)
# =====================================================================

@bp.get("/evaluaciones")
def listar_evaluaciones():
    doc = (request.args.get("docIdentidad") or "").strip()
    conds = []
    binds = {}
    if doc:
        conds.append("e.docIdentidad = :doc")
        binds["doc"] = doc
    where = f"WHERE {' AND '.join(conds)}" if conds else ""

    items = db.query(
        f"""
        SELECT e.codResena AS "codResena",
               e.calificacion AS "calificacion",
               e.indiceSeguridad AS "indiceSeguridad",
               TO_CHAR(e.fechaEmision, 'YYYY-MM-DD') AS "fechaEmision",
               e.comentario AS "comentario",
               e.verificacion AS "verificacion",
               e.docIdentidad AS "docIdentidad",
               v.nombres || ' ' || v.apellidos AS "visitante",
               e.nombreR AS "nombreR",
               e.nombreM AS "nombreM",
               e.nombreE AS "nombreE",
               e.nombreH AS "nombreH",
               e.nombreP AS "nombreP",
               e.nombreMH AS "nombreMH",
               e.nombreEH AS "nombreEH",
               CASE WHEN e.nombreR IS NOT NULL THEN 'Ruta' ELSE 'Hito' END AS "tipoObjeto",
               COALESCE(e.nombreR, e.nombreH) AS "nombreObjeto"
        FROM Evaluacion e
        JOIN Visitante v ON v.docIdentidad = e.docIdentidad
        {where}
        ORDER BY e.fechaEmision DESC, e.codResena DESC
        """,
        binds,
    )

    rutas_elegibles = []
    hitos_elegibles = []
    if doc:
        rutas_elegibles = db.query(
            """
            SELECT DISTINCT r.nombreR AS "nombreR", r.nombreM AS "nombreM", r.nombreE AS "nombreE"
            FROM Recorrido r
            WHERE r.docIdentidadVis = :doc AND r.completado = 'S'
            ORDER BY r.nombreR
            """,
            {"doc": doc},
        )
        hitos_elegibles = db.query(
            """
            SELECT nombreH AS "nombreH", nombreP AS "nombreP",
                   nombreMH AS "nombreMH", nombreEH AS "nombreEH"
            FROM pasaPor
            WHERE docIdentidad = :doc
            ORDER BY nombreH
            """,
            {"doc": doc},
        )

    return jsonify({"evaluaciones": items, "rutasElegibles": rutas_elegibles, "hitosElegibles": hitos_elegibles})


@bp.post("/evaluaciones")
def crear_evaluacion():
    body = request.get_json(force=True) or {}
    tipo = (body.get("tipo") or "").strip()
    is_ruta = tipo == "Ruta"

    with db.transaction() as conn:
        with conn.cursor() as cur:
            cod_out = cur.var(oracledb.NUMBER)
            cur.execute(
                """
                BEGIN
                  registrar_evaluacion(
                    p_calificacion    => :calificacion,
                    p_indiceSeguridad => :indiceSeguridad,
                    p_comentario      => :comentario,
                    p_docIdentidad    => :docIdentidad,
                    p_codResena       => :codResena,
                    p_nombreR         => :nombreR,
                    p_nombreM         => :nombreM,
                    p_nombreE         => :nombreE,
                    p_nombreH         => :nombreH,
                    p_nombreP         => :nombreP,
                    p_nombreMH        => :nombreMH,
                    p_nombreEH        => :nombreEH
                  );
                END;
                """,
                {
                    "calificacion": parse_int(body.get("calificacion"), "calificacion", required=True),
                    "indiceSeguridad": parse_int(body.get("indiceSeguridad"), "indiceSeguridad", required=True),
                    "comentario": (body.get("comentario") or "").strip() or None,
                    "docIdentidad": (body.get("docIdentidad") or "").strip(),
                    "codResena": cod_out,
                    "nombreR": body.get("nombreR") if is_ruta else None,
                    "nombreM": body.get("nombreM") if is_ruta else None,
                    "nombreE": body.get("nombreE") if is_ruta else None,
                    "nombreH": None if is_ruta else body.get("nombreH"),
                    "nombreP": None if is_ruta else body.get("nombreP"),
                    "nombreMH": None if is_ruta else body.get("nombreMH"),
                    "nombreEH": None if is_ruta else body.get("nombreEH"),
                },
            )
            val = cod_out.getvalue()
            return jsonify({"message": "Evaluación registrada y verificada.", "codResena": int(val) if val is not None else None})


@bp.put("/evaluaciones/<int:cod_resena>")
def update_evaluacion(cod_resena: int):
    body = request.get_json(force=True) or {}
    db.execute(
        """
        BEGIN
          editar_evaluacion(
            p_codResena       => :codResena,
            p_docIdentidad    => :docIdentidad,
            p_calificacion    => :calificacion,
            p_indiceSeguridad => :indiceSeguridad,
            p_comentario      => :comentario
          );
        END;
        """,
        {
            "codResena": cod_resena,
            "docIdentidad": (body.get("docIdentidad") or "").strip(),
            "calificacion": parse_int(body.get("calificacion"), "calificacion", required=True),
            "indiceSeguridad": parse_int(body.get("indiceSeguridad"), "indiceSeguridad", required=True),
            "comentario": (body.get("comentario") or "").strip() or None,
        },
    )
    return jsonify({"message": "Evaluación actualizada correctamente."})


@bp.delete("/evaluaciones/<int:cod_resena>")
def delete_evaluacion(cod_resena: str):
    db.execute("BEGIN eliminar_evaluacion(:codResena); END;", {"codResena": cod_resena})
    return jsonify({"message": "Evaluación eliminada por moderación."})
