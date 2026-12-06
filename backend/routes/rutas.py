from flask import Blueprint, jsonify, request
from backend.authz import current_actor, log_audit
from backend.db import db

bp = Blueprint("rutas", __name__, url_prefix="/api/rutas")


def _check_ruta_write_access(nombre_r: str, nombre_m: str, nombre_e: str):
    actor = current_actor() or {}
    role = actor.get("role")
    if role == "Institucion":
        return None
    fija = db.query(
        "SELECT 1 AS OK FROM RutaFija WHERE nombreR = :nr AND nombreM = :nm AND nombreE = :ne",
        {"nr": nombre_r, "nm": nombre_m, "ne": nombre_e},
    )
    if fija:
        log_audit("ACCESO_DENEGADO", "/api/rutas", "DENEGADO", f"Intento de editar ruta fija '{nombre_r}' por rol {role}", nivel="S")
        return jsonify({"statusCode": 403, "message": "Las rutas oficiales solo pueden ser modificadas por una institución."}), 403
    if role == "Visitante":
        din = db.query(
            'SELECT docIdentidadVis AS "doc" FROM RutaDinamica WHERE nombreR = :nr AND nombreM = :nm AND nombreE = :ne',
            {"nr": nombre_r, "nm": nombre_m, "ne": nombre_e},
        )
        if din and din[0]["doc"] != actor.get("docIdentidadVis"):
            log_audit("ACCESO_DENEGADO", "/api/rutas", "DENEGADO", f"Intento de editar ruta dinámica ajena '{nombre_r}'", nivel="S")
            return jsonify({"statusCode": 403, "message": "Solo puedes modificar tus propias rutas dinámicas."}), 403
    return None


@bp.get("")
def listar_rutas():
    args = request.args
    conds = []
    binds = {}

    if args.get("nombreE"):
        conds.append("r.nombreE = :nombreE")
        binds["nombreE"] = args["nombreE"]
    if args.get("nombreM"):
        conds.append("r.nombreM = :nombreM")
        binds["nombreM"] = args["nombreM"]
    if args.get("dificultad"):
        conds.append("r.nivelDificultad = :dificultad")
        binds["dificultad"] = args["dificultad"]
    if args.get("duracionMax"):
        try:
            binds["duracionMax"] = int(args["duracionMax"])
            conds.append("r.duracion <= :duracionMax")
        except ValueError:
            pass

    tipo = args.get("tipo")
    if tipo == "Fija":
        conds.append("EXISTS (SELECT 1 FROM RutaFija rf WHERE rf.nombreR = r.nombreR AND rf.nombreM = r.nombreM AND rf.nombreE = r.nombreE)")
    elif tipo == "Dinamica":
        conds.append("EXISTS (SELECT 1 FROM RutaDinamica rd WHERE rd.nombreR = r.nombreR AND rd.nombreM = r.nombreM AND rd.nombreE = r.nombreE)")

    if args.get("docIdentidadVis"):
        conds.append(
            "EXISTS (SELECT 1 FROM RutaDinamica rd WHERE rd.nombreR = r.nombreR AND rd.nombreM = r.nombreM AND rd.nombreE = r.nombreE AND rd.docIdentidadVis = :docIdentidadVis)"
        )
        binds["docIdentidadVis"] = args["docIdentidadVis"]
    if args.get("soloOperativas") == "S":
        conds.append("fn_ruta_operativa(r.nombreR, r.nombreM, r.nombreE) = 'S'")
    if args.get("soloAccesibles") == "S":
        conds.append("fn_ruta_accesible(r.nombreR, r.nombreM, r.nombreE) = 'S'")
    if args.get("categoria"):
        conds.append(
            """
            EXISTS (
              SELECT 1 FROM SeConformaPor scp
              JOIN Pertenece p
                ON p.nombreH = scp.nombreH AND p.nombreP = scp.nombreP
               AND p.nombreM = scp.nombreMH AND p.nombreE = scp.nombreEH
              WHERE scp.nombreR = r.nombreR AND scp.nombreM = r.nombreM AND scp.nombreE = r.nombreE
                AND LOWER(p.nombreC) = :categoria
            )
            """
        )
        binds["categoria"] = args["categoria"].strip().lower()
    if args.get("search"):
        conds.append("(LOWER(r.nombreR) LIKE :q OR LOWER(r.nombreM) LIKE :q OR LOWER(r.nombreE) LIKE :q)")
        binds["q"] = f"%{args['search'].lower()}%"

    where = f"WHERE {' AND '.join(conds)}" if conds else ""
    rows = db.query(
        f"""
        SELECT r.nombreR AS "nombreR",
               r.nombreM AS "nombreM",
               r.nombreE AS "nombreE",
               r.duracion AS "duracion",
               r.mejorHoraInicio AS "mejorHoraInicio",
               r.nivelDificultad AS "nivelDificultad",
               CASE
                 WHEN EXISTS (SELECT 1 FROM RutaFija rf WHERE rf.nombreR = r.nombreR AND rf.nombreM = r.nombreM AND rf.nombreE = r.nombreE)
                 THEN 'Fija' ELSE 'Dinamica'
               END AS "tipo",
               (SELECT rd.docIdentidadVis FROM RutaDinamica rd
                WHERE rd.nombreR = r.nombreR AND rd.nombreM = r.nombreM AND rd.nombreE = r.nombreE) AS "creadorVis",
               (SELECT COUNT(*) FROM SeConformaPor scp
                WHERE scp.nombreR = r.nombreR AND scp.nombreM = r.nombreM AND scp.nombreE = r.nombreE) AS "numHitos",
               (SELECT LISTAGG(a.codLicencia || ' (' || a.nroRegistro || ')', ', ') WITHIN GROUP (ORDER BY a.codLicencia)
                FROM Adscribe a WHERE a.nombreR = r.nombreR AND a.nombreM = r.nombreM AND a.nombreE = r.nombreE) AS "guias",
               (SELECT LISTAGG(pt.valor, ', ') WITHIN GROUP (ORDER BY pt.valor)
                FROM PrefTransporte pt WHERE pt.nombreR = r.nombreR AND pt.nombreM = r.nombreM AND pt.nombreE = r.nombreE) AS "prefTransporte",
               fn_ruta_operativa(r.nombreR, r.nombreM, r.nombreE) AS "operativa",
               fn_contar_incidencias_ruta(r.nombreR, r.nombreM, r.nombreE) AS "incidencias",
               fn_ruta_accesible(r.nombreR, r.nombreM, r.nombreE) AS "accesible"
        FROM Ruta r
        {where}
        ORDER BY r.nombreR
        """,
        binds,
    )
    return jsonify(rows)


@bp.get("/recomendador")
def recomendar():
    args = request.args
    tiempo_max = None
    if args.get("tiempoMax"):
        try:
            tiempo_max = int(args["tiempoMax"])
        except ValueError:
            pass

    binds = {
        "tiempoMax": tiempo_max,
        "soloAccesible": "S" if args.get("soloAccesible") == "S" else "N",
        "dificultad": args.get("dificultad") or None,
    }
    conds = []
    if args.get("nombreE"):
        conds.append("r.nombreE = :nombreE")
        binds["nombreE"] = args["nombreE"]
    if args.get("nombreM"):
        conds.append("r.nombreM = :nombreM")
        binds["nombreM"] = args["nombreM"]
    if args.get("modo"):
        conds.append(
            """
            EXISTS (
              SELECT 1 FROM SeDesplegaEn s
              JOIN Modos m ON m.idV = s.idV
              WHERE s.nombreR = r.nombreR AND s.nombreM = r.nombreM AND s.nombreE = r.nombreE
                AND LOWER(m.valor) LIKE :modo
            )
            """
        )
        binds["modo"] = f"%{args['modo'].lower()}%"

    where = f"WHERE {' AND '.join(conds)}" if conds else ""
    rows = db.query(
        f"""
        SELECT * FROM (
          SELECT r.nombreR AS "nombreR",
                 r.nombreM AS "nombreM",
                 r.nombreE AS "nombreE",
                 r.duracion AS "duracion",
                 r.mejorHoraInicio AS "mejorHoraInicio",
                 r.nivelDificultad AS "nivelDificultad",
                 CASE
                   WHEN EXISTS (SELECT 1 FROM RutaFija rf WHERE rf.nombreR = r.nombreR AND rf.nombreM = r.nombreM AND rf.nombreE = r.nombreE)
                   THEN 'Fija' ELSE 'Dinamica'
                 END AS "tipo",
                 (SELECT COUNT(*) FROM SeConformaPor scp
                  WHERE scp.nombreR = r.nombreR AND scp.nombreM = r.nombreM AND scp.nombreE = r.nombreE) AS "numHitos",
                 fn_ruta_operativa(r.nombreR, r.nombreM, r.nombreE) AS "operativa",
                 fn_ruta_accesible(r.nombreR, r.nombreM, r.nombreE) AS "accesible",
                 fn_contar_incidencias_ruta(r.nombreR, r.nombreM, r.nombreE) AS "incidencias",
                 fn_puntuacion_recomendacion(r.nombreR, r.nombreM, r.nombreE, :tiempoMax, :soloAccesible, :dificultad) AS "puntaje"
          FROM Ruta r
          {where}
        )
        WHERE "puntaje" > 0
        ORDER BY "puntaje" DESC, "incidencias" ASC, "duracion" ASC
        """,
        binds,
    )
    return jsonify(rows)


@bp.get("/detalle")
def detalle_ruta():
    nombre_r = request.args.get("nombreR", "")
    nombre_m = request.args.get("nombreM", "")
    nombre_e = request.args.get("nombreE", "")
    if not (nombre_r and nombre_m and nombre_e):
        return jsonify({"statusCode": 400, "message": "Debes indicar nombreR, nombreM y nombreE."}), 400

    key = {"nombreR": nombre_r, "nombreM": nombre_m, "nombreE": nombre_e}
    routes = db.query(
        """
        SELECT r.nombreR AS "nombreR",
               r.nombreM AS "nombreM",
               r.nombreE AS "nombreE",
               r.duracion AS "duracion",
               r.mejorHoraInicio AS "mejorHoraInicio",
               r.nivelDificultad AS "nivelDificultad",
               CASE
                 WHEN EXISTS (SELECT 1 FROM RutaFija rf WHERE rf.nombreR = r.nombreR AND rf.nombreM = r.nombreM AND rf.nombreE = r.nombreE)
                 THEN 'Fija' ELSE 'Dinamica'
               END AS "tipo",
               (SELECT rd.docIdentidadVis FROM RutaDinamica rd
                WHERE rd.nombreR = r.nombreR AND rd.nombreM = r.nombreM AND rd.nombreE = r.nombreE) AS "creadorVis",
               fn_ruta_operativa(r.nombreR, r.nombreM, r.nombreE) AS "operativa",
               fn_contar_incidencias_ruta(r.nombreR, r.nombreM, r.nombreE) AS "incidencias",
               fn_ruta_accesible(r.nombreR, r.nombreM, r.nombreE) AS "accesible"
        FROM Ruta r
        WHERE r.nombreR = :nombreR AND r.nombreM = :nombreM AND r.nombreE = :nombreE
        """,
        key,
    )
    if not routes:
        return jsonify({"statusCode": 404, "message": "Ruta no encontrada."}), 404

    hitos = db.query(
        """
        SELECT scp.orden AS "orden",
               scp.nombreH AS "nombreH",
               scp.nombreP AS "nombreP",
               scp.nombreMH AS "nombreMH",
               scp.nombreEH AS "nombreEH",
               h.estadoOperativo AS "estadoOperativo",
               h.libreAcceso AS "libreAcceso",
               h.latitud AS "latitud",
               h.longitud AS "longitud",
               h.elevacion AS "elevacion"
        FROM SeConformaPor scp
        JOIN Hito h ON h.nombreH = scp.nombreH AND h.nombreP = scp.nombreP AND h.nombreM = scp.nombreMH AND h.nombreE = scp.nombreEH
        WHERE scp.nombreR = :nombreR AND scp.nombreM = :nombreM AND scp.nombreE = :nombreE
        ORDER BY scp.orden
        """,
        key,
    )
    vias = db.query(
        """
        SELECT v.idV AS "idV",
               v.nombre AS "nombre",
               v.tipo AS "tipo",
               v.estadoOperativo AS "estadoOperativo",
               v.condicionTerreno AS "condicionTerreno",
               (SELECT LISTAGG(m.valor, ', ') WITHIN GROUP (ORDER BY m.valor)
                FROM Modos m WHERE m.idV = v.idV) AS "modos"
        FROM SeDesplegaEn s
        JOIN Via v ON v.idV = s.idV
        WHERE s.nombreR = :nombreR AND s.nombreM = :nombreM AND s.nombreE = :nombreE
        """,
        key,
    )
    transbordos = db.query(
        """
        SELECT p.codPT AS "codPT",
               p.nombrePT AS "nombrePT",
               p.modalidad AS "modalidad",
               p.tarifaBasica AS "tarifaBasica",
               p.nivelDiscapacidad AS "nivelDiscapacidad",
               p.estadoOperativo AS "estadoOperativo",
               p.frecuencia AS "frecuencia",
               p.apertura AS "apertura",
               p.cierre AS "cierre",
               fn_tiempo_llegada_parada(p.codPT, 1) AS "tiempoEstimadoMin",
               (SELECT LISTAGG(v.nombre || ' (' || v.estadoOperativo || ')', ', ') WITHIN GROUP (ORDER BY v.nombre)
                FROM LocalizadaEn l JOIN Via v ON v.idV = l.idV
                WHERE l.codPT = p.codPT) AS "estadoVias"
        FROM EsTransbordoDe e
        JOIN ParadaTransporte p ON p.codPT = e.codPT
        WHERE e.nombreR = :nombreR AND e.nombreM = :nombreM AND e.nombreE = :nombreE
        ORDER BY p.nombrePT
        """,
        key,
    )
    guias = db.query(
        """
        SELECT g.codLicencia AS "codLicencia",
               g.nroRegistro AS "nroRegistro",
               g.tarifa AS "tarifa"
        FROM Adscribe a
        JOIN Guia g ON g.codLicencia = a.codLicencia AND g.nroRegistro = a.nroRegistro
        WHERE a.nombreR = :nombreR AND a.nombreM = :nombreM AND a.nombreE = :nombreE
        """,
        key,
    )
    preferencias = db.query(
        'SELECT valor AS "valor" FROM PrefTransporte WHERE nombreR = :nombreR AND nombreM = :nombreM AND nombreE = :nombreE',
        key,
    )
    incidencias = db.query(
        """
        SELECT i.numReporte AS "numReporte",
               i.descripcion AS "descripcion",
               TO_CHAR(i.fechaDeteccion, 'YYYY-MM-DD') AS "fechaDeteccion",
               i.horaDeteccion AS "horaDeteccion",
               TO_CHAR(i.fechaEstimadaResolucion, 'YYYY-MM-DD') AS "fechaEstimadaResolucion",
               i.nivelSeveridad AS "nivelSeveridad",
               i.estadoOperativo AS "estadoOperativo",
               CASE WHEN i.idV IS NOT NULL THEN 'Via: ' || (SELECT v.nombre FROM Via v WHERE v.idV = i.idV)
                    ELSE 'Hito: ' || i.nombreH END AS "afectado"
        FROM Incidencia i
        WHERE i.estadoOperativo IN ('preliminar', 'activo')
          AND (
            i.idV IN (SELECT s.idV FROM SeDesplegaEn s WHERE s.nombreR = :nombreR AND s.nombreM = :nombreM AND s.nombreE = :nombreE)
            OR EXISTS (
              SELECT 1 FROM SeConformaPor scp
              WHERE scp.nombreR = :nombreR AND scp.nombreM = :nombreM AND scp.nombreE = :nombreE
                AND scp.nombreH = i.nombreH AND scp.nombreP = i.nombreP AND scp.nombreMH = i.nombreMH AND scp.nombreEH = i.nombreEH
            )
          )
        ORDER BY i.numReporte DESC
        """,
        key,
    )

    experiencias = db.query(
        """
        SELECT ex.titulo AS "titulo",
               TO_CHAR(ex.fechaActivacion, 'YYYY-MM-DD') AS "fechaActivacion",
               TO_CHAR(ex.fechaVencimiento, 'YYYY-MM-DD') AS "fechaVencimiento",
               ex.descripcion AS "descripcion",
               ex.precioTotal AS "precioTotal",
               ex.descuento AS "descuento",
               ROUND(ex.precioTotal * (1 - ex.descuento / 100), 2) AS "precioFinal",
               ex.cupoMaxParticipantes AS "cupoMaxParticipantes",
               (SELECT COUNT(*) FROM canjea ca
                 WHERE ca.titulo = ex.titulo AND ca.fechaActivacion = ex.fechaActivacion) AS "cuposUsados",
               ex.codPromocional AS "codPromocional",
               c.razonSocial AS "comercio"
        FROM Experiencia ex
        JOIN Comercio c ON c.rifJ = ex.rifJ
        WHERE ex.nombreR = :nombreR AND ex.nombreM = :nombreM AND ex.nombreE = :nombreE
          AND TRUNC(SYSDATE) BETWEEN TRUNC(ex.fechaActivacion) AND TRUNC(ex.fechaVencimiento)
        ORDER BY ex.fechaVencimiento ASC
        """,
        key,
    )
    eval_res = db.query(
        """
        SELECT COUNT(*) AS "total",
               ROUND(AVG(calificacion), 2) AS "promedio",
               ROUND(AVG(indiceSeguridad), 2) AS "seguridadPromedio"
        FROM Evaluacion
        WHERE nombreR = :nombreR AND nombreM = :nombreM AND nombreE = :nombreE
        """,
        key,
    )
    eval_items = db.query(
        """
        SELECT codResena AS "codResena",
               calificacion AS "calificacion",
               indiceSeguridad AS "seguridad",
               comentario AS "opinion",
               TO_CHAR(fechaEmision, 'YYYY-MM-DD') AS "fecha",
               docIdentidad AS "docIdentidad"
        FROM Evaluacion
        WHERE nombreR = :nombreR AND nombreM = :nombreM AND nombreE = :nombreE
        ORDER BY fechaEmision DESC, codResena DESC
        """,
        key,
    )
    ev_row = eval_res[0] if eval_res else {}
    evaluaciones = {
        "total": int(ev_row.get("total") or 0),
        "promedio": float(ev_row["promedio"]) if ev_row.get("promedio") is not None else None,
        "seguridadPromedio": float(ev_row["seguridadPromedio"]) if ev_row.get("seguridadPromedio") is not None else None,
        "items": eval_items,
    }

    return jsonify(
        {
            "ruta": routes[0],
            "hitos": hitos,
            "vias": vias,
            "transbordos": transbordos,
            "guias": guias,
            "preferencias": [p["valor"] for p in preferencias],
            "incidencias": incidencias,
            "experiencias": experiencias,
            "evaluaciones": evaluaciones,
        }
    )


def _agregar_hitos_extra(cur, body: dict, hitos: list[dict]):
    for h in hitos[2:]:
        cur.execute(
            """
            BEGIN
              sp_agregar_hito_ruta(:nombreR, :nombreM, :nombreE, :nombreH, :nombreP, :nombreMH, :nombreEH);
            END;
            """,
            {
                "nombreR": body.get("nombreR"),
                "nombreM": body.get("nombreM"),
                "nombreE": body.get("nombreE"),
                "nombreH": h.get("nombreH"),
                "nombreP": h.get("nombreP"),
                "nombreMH": h.get("nombreM") or body.get("nombreM"),
                "nombreEH": h.get("nombreE") or body.get("nombreE"),
            },
        )


def _validar_primeros_hitos_origen(body: dict, hitos: list[dict]):
    m_ruta = body.get("nombreM")
    e_ruta = body.get("nombreE")
    for idx in (0, 1):
        hm = hitos[idx].get("nombreM") or hitos[idx].get("nombreMH")
        he = hitos[idx].get("nombreE") or hitos[idx].get("nombreEH")
        if (hm and hm != m_ruta) or (he and he != e_ruta):
            return (
                f"Los primeros 2 hitos deben pertenecer al municipio/estado de origen de la ruta ({m_ruta}, {e_ruta}). "
                "Puedes agregar hitos de municipios vecinos a partir de la posicion 3."
            )
    return None


@bp.post("/fijas")
def crear_ruta_fija():
    body = request.get_json(force=True) or {}
    hitos = body.get("hitos") or []
    if len(hitos) < 2:
        return jsonify({"statusCode": 400, "message": "Toda ruta necesita al menos 2 hitos iniciales."}), 400
    err_msg = _validar_primeros_hitos_origen(body, hitos)
    if err_msg:
        return jsonify({"statusCode": 400, "message": err_msg}), 400

    with db.transaction() as conn:
        with conn.cursor() as cur:
            cur.execute(
                """
                BEGIN
                  sp_crear_ruta_fija(
                    p_nombreR         => :nombreR,
                    p_nombreM         => :nombreM,
                    p_nombreE         => :nombreE,
                    p_duracion        => :duracion,
                    p_mejorHoraInicio => :mejorHoraInicio,
                    p_nivelDificultad => :nivelDificultad,
                    p_idV             => :idV,
                    p_hito1           => :hito1,
                    p_parroquia1      => :parroquia1,
                    p_hito2           => :hito2,
                    p_parroquia2      => :parroquia2
                  );
                END;
                """,
                {
                    "nombreR": body.get("nombreR"),
                    "nombreM": body.get("nombreM"),
                    "nombreE": body.get("nombreE"),
                    "duracion": int(body.get("duracion")),
                    "mejorHoraInicio": body.get("mejorHoraInicio"),
                    "nivelDificultad": body.get("nivelDificultad"),
                    "idV": int(body.get("idV")),
                    "hito1": hitos[0]["nombreH"],
                    "parroquia1": hitos[0]["nombreP"],
                    "hito2": hitos[1]["nombreH"],
                    "parroquia2": hitos[1]["nombreP"],
                },
            )
            _agregar_hitos_extra(cur, body, hitos)
            if body.get("codLicencia") and body.get("nroRegistro"):
                cur.execute(
                    "BEGIN sp_asignar_guia_ruta(:codLicencia, :nroRegistro, :nombreR, :nombreM, :nombreE); END;",
                    {
                        "codLicencia": body["codLicencia"],
                        "nroRegistro": body["nroRegistro"],
                        "nombreR": body.get("nombreR"),
                        "nombreM": body.get("nombreM"),
                        "nombreE": body.get("nombreE"),
                    },
                )
    return jsonify({"message": "Ruta fija creada correctamente."})


@bp.post("/dinamicas")
def crear_ruta_dinamica():
    actor = current_actor() or {}
    body = request.get_json(force=True) or {}
    if actor.get("role") == "Visitante" and actor.get("docIdentidadVis"):
        body = {**body, "docIdentidadVis": actor["docIdentidadVis"]}
    hitos = body.get("hitos") or []
    if len(hitos) < 2:
        return jsonify({"statusCode": 400, "message": "Una ruta dinamica necesita al menos 2 hitos."}), 400
    err_msg = _validar_primeros_hitos_origen(body, hitos)
    if err_msg:
        return jsonify({"statusCode": 400, "message": err_msg}), 400

    prefs = body.get("preferencias")
    if not isinstance(prefs, list):
        prefs = [body["prefTransporte"]] if body.get("prefTransporte") else []

    with db.transaction() as conn:
        with conn.cursor() as cur:
            cur.execute(
                """
                BEGIN
                  sp_crear_ruta_dinamica(
                    p_nombreR         => :nombreR,
                    p_nombreM         => :nombreM,
                    p_nombreE         => :nombreE,
                    p_docIdentidadVis => :docIdentidadVis,
                    p_duracion        => :duracion,
                    p_mejorHoraInicio => :mejorHoraInicio,
                    p_nivelDificultad => :nivelDificultad,
                    p_prefTransporte  => :prefTransporte,
                    p_idV             => :idV,
                    p_hito1           => :hito1,
                    p_parroquia1      => :parroquia1,
                    p_hito2           => :hito2,
                    p_parroquia2      => :parroquia2
                  );
                END;
                """,
                {
                    "nombreR": body.get("nombreR"),
                    "nombreM": body.get("nombreM"),
                    "nombreE": body.get("nombreE"),
                    "docIdentidadVis": body.get("docIdentidadVis"),
                    "duracion": int(body.get("duracion")),
                    "mejorHoraInicio": body.get("mejorHoraInicio"),
                    "nivelDificultad": body.get("nivelDificultad"),
                    "prefTransporte": prefs[0] if prefs else None,
                    "idV": int(body.get("idV")),
                    "hito1": hitos[0]["nombreH"],
                    "parroquia1": hitos[0]["nombreP"],
                    "hito2": hitos[1]["nombreH"],
                    "parroquia2": hitos[1]["nombreP"],
                },
            )
            _agregar_hitos_extra(cur, body, hitos)
            for p in prefs[1:]:
                cur.execute(
                    "INSERT INTO PrefTransporte (nombreR, nombreM, nombreE, valor) VALUES (:nombreR, :nombreM, :nombreE, :valor)",
                    {
                        "nombreR": body.get("nombreR"),
                        "nombreM": body.get("nombreM"),
                        "nombreE": body.get("nombreE"),
                        "valor": p,
                    },
                )
    return jsonify({"message": "Ruta dinamica guardada correctamente."})


@bp.patch("")
def actualizar_ruta():
    body = request.get_json(force=True) or {}
    denied = _check_ruta_write_access(body.get("nombreR", ""), body.get("nombreM", ""), body.get("nombreE", ""))
    if denied:
        return denied
    db.execute(
        """
        BEGIN
          sp_actualizar_ruta(
            p_nombreR         => :nombreR,
            p_nombreM         => :nombreM,
            p_nombreE         => :nombreE,
            p_duracion        => :duracion,
            p_mejorHoraInicio => :mejorHoraInicio,
            p_nivelDificultad => :nivelDificultad
          );
        END;
        """,
        {
            "nombreR": body.get("nombreR"),
            "nombreM": body.get("nombreM"),
            "nombreE": body.get("nombreE"),
            "duracion": int(body.get("duracion")),
            "mejorHoraInicio": body.get("mejorHoraInicio"),
            "nivelDificultad": body.get("nivelDificultad"),
        },
    )
    return jsonify({"message": "Ruta actualizada correctamente."})


@bp.post("/hitos")
def agregar_hito():
    body = request.get_json(force=True) or {}
    denied = _check_ruta_write_access(body.get("nombreR", ""), body.get("nombreM", ""), body.get("nombreE", ""))
    if denied:
        return denied
    db.execute(
        "BEGIN sp_agregar_hito_ruta(:nombreR, :nombreM, :nombreE, :nombreH, :nombreP, :nombreMH, :nombreEH); END;",
        {
            "nombreR": body.get("nombreR"),
            "nombreM": body.get("nombreM"),
            "nombreE": body.get("nombreE"),
            "nombreH": body.get("nombreH"),
            "nombreP": body.get("nombreP"),
            "nombreMH": body.get("nombreMH") or body.get("nombreM"),
            "nombreEH": body.get("nombreEH") or body.get("nombreE"),
        },
    )
    return jsonify({"message": "Hito agregado al final de la ruta."})


@bp.delete("/hitos")
def quitar_hito():
    body = request.get_json(force=True) or {}
    denied = _check_ruta_write_access(body.get("nombreR", ""), body.get("nombreM", ""), body.get("nombreE", ""))
    if denied:
        return denied
    db.execute(
        "BEGIN sp_quitar_hito_ruta(:nombreR, :nombreM, :nombreE, :orden); END;",
        {
            "nombreR": body.get("nombreR"),
            "nombreM": body.get("nombreM"),
            "nombreE": body.get("nombreE"),
            "orden": int(body.get("orden")),
        },
    )
    return jsonify({"message": "Hito removido de la ruta."})


@bp.patch("/hitos/reordenar")
def reordenar_hito():
    body = request.get_json(force=True) or {}
    denied = _check_ruta_write_access(body.get("nombreR", ""), body.get("nombreM", ""), body.get("nombreE", ""))
    if denied:
        return denied
    db.execute(
        "BEGIN sp_reordenar_hito_ruta(:nombreR, :nombreM, :nombreE, :ordenA, :ordenB); END;",
        {
            "nombreR": body.get("nombreR"),
            "nombreM": body.get("nombreM"),
            "nombreE": body.get("nombreE"),
            "ordenA": int(body.get("ordenA")),
            "ordenB": int(body.get("ordenB")),
        },
    )
    return jsonify({"message": "Orden de hitos actualizado."})


@bp.post("/guias")
def asignar_guia():
    body = request.get_json(force=True) or {}
    db.execute(
        "BEGIN sp_asignar_guia_ruta(:codLicencia, :nroRegistro, :nombreR, :nombreM, :nombreE); END;",
        {
            "codLicencia": body.get("codLicencia"),
            "nroRegistro": body.get("nroRegistro"),
            "nombreR": body.get("nombreR"),
            "nombreM": body.get("nombreM"),
            "nombreE": body.get("nombreE"),
        },
    )
    return jsonify({"message": "Guia adscrito a la ruta."})


@bp.post("/transbordos")
def agregar_transbordo():
    body = request.get_json(force=True) or {}
    db.execute(
        "INSERT INTO EsTransbordoDe (codPT, nombreR, nombreM, nombreE) VALUES (:codPT, :nombreR, :nombreM, :nombreE)",
        {
            "codPT": body.get("codPT"),
            "nombreR": body.get("nombreR"),
            "nombreM": body.get("nombreM"),
            "nombreE": body.get("nombreE"),
        },
    )
    return jsonify({"message": "Punto de transbordo asociado a la ruta."})


@bp.delete("/transbordos")
def quitar_transbordo():
    body = request.get_json(force=True) or {}
    db.execute(
        "DELETE FROM EsTransbordoDe WHERE codPT = :codPT AND nombreR = :nombreR AND nombreM = :nombreM AND nombreE = :nombreE",
        {
            "codPT": body.get("codPT"),
            "nombreR": body.get("nombreR"),
            "nombreM": body.get("nombreM"),
            "nombreE": body.get("nombreE"),
        },
    )
    return jsonify({"message": "Transbordo removido de la ruta."})


@bp.delete("/dinamicas")
def eliminar_dinamica():
    body = request.get_json(force=True) or {}
    denied = _check_ruta_write_access(body.get("nombreR", ""), body.get("nombreM", ""), body.get("nombreE", ""))
    if denied:
        return denied
    db.execute(
        "BEGIN sp_eliminar_ruta_dinamica(:nombreR, :nombreM, :nombreE); END;",
        {
            "nombreR": body.get("nombreR"),
            "nombreM": body.get("nombreM"),
            "nombreE": body.get("nombreE"),
        },
    )
    return jsonify({"message": "Ruta dinamica eliminada."})
