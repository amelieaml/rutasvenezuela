from flask import Blueprint, jsonify, request
from backend.db import db
from backend.validation import InvalidPayload, parse_float

bp = Blueprint("hitos", __name__, url_prefix="/api/hitos")


@bp.get("")
def listar_hitos():
    nombre_e = request.args.get("nombreE")
    nombre_m = request.args.get("nombreM")
    nombre_p = request.args.get("nombreP")
    categoria = request.args.get("categoria")
    estado = request.args.get("estado")
    disponible_hoy = request.args.get("disponibleHoy")
    libre_acceso = request.args.get("libreAcceso")
    search = request.args.get("search")

    conds = []
    binds = {}
    if nombre_e:
        conds.append("v.nombreE = :nombreE")
        binds["nombreE"] = nombre_e
    if nombre_m:
        conds.append("v.nombreM = :nombreM")
        binds["nombreM"] = nombre_m
    if nombre_p:
        conds.append("v.nombreP = :nombreP")
        binds["nombreP"] = nombre_p
    if categoria:
        conds.append("LOWER(NVL(v.categorias, '')) LIKE :cat")
        binds["cat"] = f"%{categoria.lower()}%"
    if estado:
        conds.append("v.estadoOperativo = :estado")
        binds["estado"] = estado
    if disponible_hoy == "S":
        conds.append("v.disponible_ahora = 'S'")
    if libre_acceso == "S":
        conds.append("v.libreAcceso = 'S'")
    if search:
        conds.append(
            "(LOWER(v.nombreH) LIKE :q OR LOWER(v.nombreP) LIKE :q "
            "OR LOWER(v.nombreM) LIKE :q OR LOWER(v.nombreE) LIKE :q)"
        )
        binds["q"] = f"%{search.lower()}%"

    where = f"WHERE {' AND '.join(conds)}" if conds else ""
    sql_vista = f"""
        SELECT v.nombreH AS "nombreH",
               v.nombreP AS "nombreP",
               v.nombreM AS "nombreM",
               v.nombreE AS "nombreE",
               v.estadoOperativo AS "estadoOperativo",
               v.libreAcceso AS "libreAcceso",
               v.disponible_ahora AS "disponibleAhora",
               v.latitud AS "latitud",
               v.longitud AS "longitud",
               v.elevacion AS "elevacion",
               v.categorias AS "categorias",
               v.total_anclajes_ra AS "totalAnclajesRa",
               v.total_rutas AS "totalRutas",
               LISTAGG(
                 CASE WHEN ho.dia IS NOT NULL
                      THEN ho.dia || ' ' || ho.horaApertura || '-' || ho.horaCierre
                 END,
                 ' | '
               ) WITHIN GROUP (ORDER BY CASE ho.dia
                   WHEN 'Lunes' THEN 1 WHEN 'Martes' THEN 2 WHEN 'Miercoles' THEN 3
                   WHEN 'Jueves' THEN 4 WHEN 'Viernes' THEN 5 WHEN 'Sabado' THEN 6 ELSE 7
               END) AS "horarioResumen"
        FROM vw_ficha_hitos v
        LEFT JOIN Horario ho
          ON ho.nombreH = v.nombreH AND ho.nombreP = v.nombreP
         AND ho.nombreM = v.nombreM AND ho.nombreE = v.nombreE
        {where}
        GROUP BY v.nombreH, v.nombreP, v.nombreM, v.nombreE,
                 v.estadoOperativo, v.libreAcceso, v.disponible_ahora,
                 v.latitud, v.longitud, v.elevacion,
                 v.categorias, v.total_anclajes_ra, v.total_rutas
        ORDER BY v.nombreE, v.nombreM, v.nombreH
        """
    try:
        rows = db.query(sql_vista, binds)
    except Exception:
        sql_fallback = f"""
        SELECT v.nombreH AS "nombreH",
               v.nombreP AS "nombreP",
               v.nombreM AS "nombreM",
               v.nombreE AS "nombreE",
               v.estadoOperativo AS "estadoOperativo",
               v.libreAcceso AS "libreAcceso",
               v.disponible_ahora AS "disponibleAhora",
               v.latitud AS "latitud",
               v.longitud AS "longitud",
               v.elevacion AS "elevacion",
               v.categorias AS "categorias",
               v.total_anclajes_ra AS "totalAnclajesRa",
               v.total_rutas AS "totalRutas",
               LISTAGG(
                 CASE WHEN ho.dia IS NOT NULL
                      THEN ho.dia || ' ' || ho.horaApertura || '-' || ho.horaCierre
                 END,
                 ' | '
               ) WITHIN GROUP (ORDER BY CASE ho.dia
                   WHEN 'Lunes' THEN 1 WHEN 'Martes' THEN 2 WHEN 'Miercoles' THEN 3
                   WHEN 'Jueves' THEN 4 WHEN 'Viernes' THEN 5 WHEN 'Sabado' THEN 6 ELSE 7
               END) AS "horarioResumen"
        FROM (
            SELECT h.nombreH, h.nombreP, h.nombreM, h.nombreE,
                   h.estadoOperativo, h.libreAcceso,
                   fn_hito_disponible_hoy(h.nombreH, h.nombreP, h.nombreM, h.nombreE) AS disponible_ahora,
                   h.latitud, h.longitud, h.elevacion,
                   LISTAGG(DISTINCT p.nombreC, ', ') WITHIN GROUP (ORDER BY p.nombreC) AS categorias,
                   COUNT(DISTINCT pa.idAnclaje) AS total_anclajes_ra,
                   COUNT(DISTINCT sc.nombreR || '|' || sc.nombreM || '|' || sc.nombreE) AS total_rutas
            FROM Hito h
            LEFT JOIN Pertenece p
              ON p.nombreH = h.nombreH AND p.nombreP = h.nombreP AND p.nombreM = h.nombreM AND p.nombreE = h.nombreE
            LEFT JOIN PuntoAnclaje pa
              ON pa.nombreH = h.nombreH AND pa.nombreP = h.nombreP AND pa.nombreM = h.nombreM AND pa.nombreE = h.nombreE
            LEFT JOIN SeConformaPor sc
              ON sc.nombreH = h.nombreH AND sc.nombreP = h.nombreP AND sc.nombreMH = h.nombreM AND sc.nombreEH = h.nombreE
            GROUP BY h.nombreH, h.nombreP, h.nombreM, h.nombreE,
                     h.estadoOperativo, h.libreAcceso, h.latitud, h.longitud, h.elevacion
        ) v
        LEFT JOIN Horario ho
          ON ho.nombreH = v.nombreH AND ho.nombreP = v.nombreP
         AND ho.nombreM = v.nombreM AND ho.nombreE = v.nombreE
        {where}
        GROUP BY v.nombreH, v.nombreP, v.nombreM, v.nombreE,
                 v.estadoOperativo, v.libreAcceso, v.disponible_ahora,
                 v.latitud, v.longitud, v.elevacion,
                 v.categorias, v.total_anclajes_ra, v.total_rutas
        ORDER BY v.nombreE, v.nombreM, v.nombreH
        """
        rows = db.query(sql_fallback, binds)
    return jsonify(rows)


@bp.get("/ficha")
def get_ficha_hito():
    key = {
        "nombreH": request.args.get("nombreH", ""),
        "nombreP": request.args.get("nombreP", ""),
        "nombreM": request.args.get("nombreM", ""),
        "nombreE": request.args.get("nombreE", ""),
    }

    try:
        rows = db.query(
            """
            SELECT nombreH AS "nombreH",
                   nombreP AS "nombreP",
                   nombreM AS "nombreM",
                   nombreE AS "nombreE",
                   estadoOperativo AS "estadoOperativo",
                   libreAcceso AS "libreAcceso",
                   disponible_ahora AS "disponibleAhora",
                   latitud AS "latitud",
                   longitud AS "longitud",
                   elevacion AS "elevacion",
                   categorias AS "categorias",
                   total_anclajes_ra AS "totalAnclajesRa",
                   total_rutas AS "totalRutas"
            FROM vw_ficha_hitos
            WHERE nombreH = :nombreH AND nombreP = :nombreP
              AND nombreM = :nombreM AND nombreE = :nombreE
            """,
            key,
        )
    except Exception:
        rows = db.query(
            """
            SELECT h.nombreH AS "nombreH",
                   h.nombreP AS "nombreP",
                   h.nombreM AS "nombreM",
                   h.nombreE AS "nombreE",
                   h.estadoOperativo AS "estadoOperativo",
                   h.libreAcceso AS "libreAcceso",
                   fn_hito_disponible_hoy(h.nombreH, h.nombreP, h.nombreM, h.nombreE) AS "disponibleAhora",
                   h.latitud AS "latitud",
                   h.longitud AS "longitud",
                   h.elevacion AS "elevacion",
                   LISTAGG(DISTINCT p.nombreC, ', ') WITHIN GROUP (ORDER BY p.nombreC) AS "categorias",
                   COUNT(DISTINCT pa.idAnclaje) AS "totalAnclajesRa",
                   COUNT(DISTINCT sc.nombreR || '|' || sc.nombreM || '|' || sc.nombreE) AS "totalRutas"
            FROM Hito h
            LEFT JOIN Pertenece p
              ON p.nombreH = h.nombreH AND p.nombreP = h.nombreP AND p.nombreM = h.nombreM AND p.nombreE = h.nombreE
            LEFT JOIN PuntoAnclaje pa
              ON pa.nombreH = h.nombreH AND pa.nombreP = h.nombreP AND pa.nombreM = h.nombreM AND pa.nombreE = h.nombreE
            LEFT JOIN SeConformaPor sc
              ON sc.nombreH = h.nombreH AND sc.nombreP = h.nombreP AND sc.nombreMH = h.nombreM AND sc.nombreEH = h.nombreE
            WHERE h.nombreH = :nombreH AND h.nombreP = :nombreP
              AND h.nombreM = :nombreM AND h.nombreE = :nombreE
            GROUP BY h.nombreH, h.nombreP, h.nombreM, h.nombreE,
                     h.estadoOperativo, h.libreAcceso, h.latitud, h.longitud, h.elevacion
            """,
            key,
        )
    if not rows:
        return jsonify({"statusCode": 404, "message": "Hito no encontrado."}), 404

    horarios = db.query(
        """
        SELECT dia AS "dia",
               horaApertura AS "horaApertura",
               horaCierre AS "horaCierre"
        FROM Horario
        WHERE nombreH = :nombreH AND nombreP = :nombreP
          AND nombreM = :nombreM AND nombreE = :nombreE
        ORDER BY CASE dia
            WHEN 'Lunes' THEN 1 WHEN 'Martes' THEN 2 WHEN 'Miercoles' THEN 3
            WHEN 'Jueves' THEN 4 WHEN 'Viernes' THEN 5 WHEN 'Sabado' THEN 6 ELSE 7
        END
        """,
        key,
    )

    anclajes = db.query(
        """
        SELECT idAnclaje AS "idAnclaje",
               escalaVisualizacion AS "escalaVisualizacion",
               rotacion AS "rotacion",
               azimut AS "azimut",
               latitud AS "latitud",
               longitud AS "longitud",
               altitud AS "altitud",
               inclinacion AS "inclinacion",
               radio AS "radio",
               codRecurso3D AS "codRecurso3D"
        FROM PuntoAnclaje
        WHERE nombreH = :nombreH AND nombreP = :nombreP
          AND nombreM = :nombreM AND nombreE = :nombreE
        ORDER BY idAnclaje
        """,
        key,
    )

    rutas = db.query(
        """
        SELECT r.nombreR AS "nombreR",
               r.nombreM AS "nombreM",
               r.nombreE AS "nombreE",
               r.duracion AS "duracion",
               r.nivelDificultad AS "nivelDificultad",
               scp.orden AS "orden",
               COUNT(scp2.nombreH) AS "totalHitos",
               CASE WHEN rf.nombreR IS NOT NULL THEN 'Fija' ELSE 'Dinamica' END AS "tipo"
        FROM SeConformaPor scp
        JOIN Ruta r
          ON r.nombreR = scp.nombreR AND r.nombreM = scp.nombreM AND r.nombreE = scp.nombreE
        LEFT JOIN SeConformaPor scp2
          ON scp2.nombreR = r.nombreR AND scp2.nombreM = r.nombreM AND scp2.nombreE = r.nombreE
        LEFT JOIN RutaFija rf
          ON rf.nombreR = r.nombreR AND rf.nombreM = r.nombreM AND rf.nombreE = r.nombreE
        WHERE scp.nombreH = :nombreH AND scp.nombreP = :nombreP
          AND scp.nombreMH = :nombreM AND scp.nombreEH = :nombreE
        GROUP BY r.nombreR, r.nombreM, r.nombreE, r.duracion, r.nivelDificultad, scp.orden, rf.nombreR
        ORDER BY r.nombreR
        """,
        key,
    )

    paradas = db.query(
        """
        SELECT p.codPT AS "codPT",
               p.nombrePT AS "nombrePT",
               p.modalidad AS "modalidad",
               p.tarifaBasica AS "tarifaBasica",
               p.nivelDiscapacidad AS "nivelDiscapacidad",
               p.estadoOperativo AS "estadoOperativo",
               fn_tiempo_llegada_parada(p.codPT, 1) AS "tiempoEstimadoMin"
        FROM AllegadaA a
        JOIN ParadaTransporte p ON p.codPT = a.codPT
        WHERE a.nombreH = :nombreH AND a.nombreP = :nombreP
          AND a.nombreMH = :nombreM AND a.nombreEH = :nombreE
        ORDER BY p.nombrePT
        """,
        key,
    )

    incidencias = db.query(
        """
        SELECT numReporte AS "numReporte",
               descripcion AS "descripcion",
               TO_CHAR(fechaDeteccion, 'YYYY-MM-DD') AS "fechaDeteccion",
               TO_CHAR(fechaEstimadaResolucion, 'YYYY-MM-DD') AS "fechaEstimadaResolucion",
               nivelSeveridad AS "nivelSeveridad",
               estadoOperativo AS "estadoOperativo"
        FROM Incidencia
        WHERE nombreH = :nombreH AND nombreP = :nombreP
          AND nombreMH = :nombreM AND nombreEH = :nombreE
          AND estadoOperativo IN ('preliminar', 'activo')
        ORDER BY numReporte DESC
        """,
        key,
    )

    eventos = db.query(
        """
        SELECT e.idE AS "idE",
               e.nombre AS "nombre",
               e.descripcion AS "descripcion",
               TO_CHAR(e.fechaInicio, 'YYYY-MM-DD') AS "fechaInicio",
               TO_CHAR(e.fechaFin, 'YYYY-MM-DD') AS "fechaFin"
        FROM Evento e
        JOIN esSedeDe s ON s.idE = e.idE
        WHERE s.nombreH = :nombreH AND s.nombreP = :nombreP
          AND s.nombreM = :nombreM AND s.nombreE = :nombreE
        ORDER BY e.fechaInicio DESC, e.idE
        """,
        key,
    )

    # Valoraciones: consulta defensiva compatible con el esquema real de Evaluacion (M3)
    valoraciones = {"promedio": None, "seguridadPromedio": None, "total": 0, "items": []}
    try:
        val_rows = db.query(
            """
            SELECT AVG(e.calificacion) AS "promedio",
                   AVG(e.indiceSeguridad) AS "seguridadPromedio",
                   COUNT(*) AS "total"
            FROM Evaluacion e
            WHERE e.nombreH = :nombreH AND e.nombreP = :nombreP
              AND e.nombreMH = :nombreM AND e.nombreEH = :nombreE
            """,
            key,
        )
        if val_rows:
            total = int(val_rows[0].get("total") or 0)
            prom = val_rows[0].get("promedio")
            seg_prom = val_rows[0].get("seguridadPromedio")
            items = []
            if total > 0:
                items = db.query(
                    """
                    SELECT e.calificacion AS "calificacion",
                           e.indiceSeguridad AS "seguridad",
                           e.comentario AS "opinion",
                           TO_CHAR(e.fechaEmision, 'YYYY-MM-DD') AS "fecha"
                    FROM Evaluacion e
                    WHERE e.nombreH = :nombreH AND e.nombreP = :nombreP
                      AND e.nombreMH = :nombreM AND e.nombreEH = :nombreE
                    ORDER BY e.fechaEmision DESC, e.codResena DESC
                    FETCH FIRST 10 ROWS ONLY
                    """,
                    key,
                )
            valoraciones = {
                "promedio": float(prom) if prom is not None else None,
                "seguridadPromedio": float(seg_prom) if seg_prom is not None else None,
                "total": total,
                "items": items,
            }
    except Exception:
        pass

    return jsonify(
        {
            "hito": rows[0],
            "horarios": horarios,
            "anclajes": anclajes,
            "rutas": rutas,
            "paradas": paradas,
            "incidencias": incidencias,
            "eventos": eventos,
            "valoraciones": valoraciones,
        }
    )


@bp.post("")
def registrar_hito():
    body = request.get_json(force=True) or {}
    elev_val = parse_float(body.get("elevacion"), "elevacion")
    lat_val = parse_float(body.get("latitud"), "latitud", required=True)
    lon_val = parse_float(body.get("longitud"), "longitud", required=True)
    categorias = body.get("categorias") or []
    if isinstance(categorias, str):
        categorias = [c.strip() for c in categorias.split(",") if c.strip()]
    cat_inicial = categorias[0] if categorias else (body.get("categoria") or "").strip()
    if not cat_inicial:
        raise InvalidPayload("Debe indicar al menos una categoria.")

    nombre_h = (body.get("nombreH") or "").strip()
    nombre_p = (body.get("nombreP") or "").strip()
    nombre_m = (body.get("nombreM") or "").strip()
    nombre_e = (body.get("nombreE") or "").strip()

    # Una sola transaccion: hito + categorias extra + horarios se confirman juntos.
    with db.transaction() as conn:
        with conn.cursor() as cur:
            cur.execute(
                """
                BEGIN
                  sp_registrar_hito(
                    p_nombreH         => :nombreH,
                    p_nombreP         => :nombreP,
                    p_nombreM         => :nombreM,
                    p_nombreE         => :nombreE,
                    p_estadoOperativo => :estadoOperativo,
                    p_libreAcceso     => :libreAcceso,
                    p_latitud         => :latitud,
                    p_longitud        => :longitud,
                    p_elevacion       => :elevacion,
                    p_nombreC         => :nombreC
                  );
                END;
                """,
                {
                    "nombreH": nombre_h,
                    "nombreP": nombre_p,
                    "nombreM": nombre_m,
                    "nombreE": nombre_e,
                    "estadoOperativo": body.get("estadoOperativo") or "disponible",
                    "libreAcceso": body.get("libreAcceso") or "S",
                    "latitud": lat_val,
                    "longitud": lon_val,
                    "elevacion": elev_val,
                    "nombreC": cat_inicial,
                },
            )

            for extra_cat in categorias[1:]:
                cur.execute(
                    """
                    BEGIN
                      INSERT INTO Pertenece (nombreH, nombreP, nombreM, nombreE, nombreC)
                      VALUES (:nombreH, :nombreP, :nombreM, :nombreE, :nombreC);
                    EXCEPTION WHEN DUP_VAL_ON_INDEX THEN NULL;
                    END;
                    """,
                    {
                        "nombreH": nombre_h,
                        "nombreP": nombre_p,
                        "nombreM": nombre_m,
                        "nombreE": nombre_e,
                        "nombreC": extra_cat,
                    },
                )

            for h in body.get("horarios") or []:
                if not isinstance(h, dict):
                    raise InvalidPayload("Cada horario debe ser un objeto con dia, horaApertura y horaCierre.")
                if h.get("dia") and h.get("horaApertura") and h.get("horaCierre"):
                    cur.execute(
                        """
                        INSERT INTO Horario (dia, horaApertura, horaCierre, nombreH, nombreP, nombreM, nombreE)
                        VALUES (:dia, :horaApertura, :horaCierre, :nombreH, :nombreP, :nombreM, :nombreE)
                        """,
                        {
                            "dia": h["dia"],
                            "horaApertura": h["horaApertura"],
                            "horaCierre": h["horaCierre"],
                            "nombreH": nombre_h,
                            "nombreP": nombre_p,
                            "nombreM": nombre_m,
                            "nombreE": nombre_e,
                        },
                    )

    return jsonify({"message": "Hito registrado correctamente."})


@bp.put("")
def actualizar_hito():
    body = request.get_json(force=True) or {}
    elev_val = parse_float(body.get("elevacion"), "elevacion")
    lat_val = parse_float(body.get("latitud"), "latitud")
    lon_val = parse_float(body.get("longitud"), "longitud")
    horarios_nuevos = None
    if "horarios" in body:
        if not isinstance(body["horarios"], list):
            raise InvalidPayload("Los horarios deben enviarse como una lista.")
        horarios_nuevos = {}
        for horario in body["horarios"]:
            if not isinstance(horario, dict):
                raise InvalidPayload("Cada horario debe ser un objeto con dia, horaApertura y horaCierre.")
            dia = horario.get("dia")
            apertura = horario.get("horaApertura")
            cierre = horario.get("horaCierre")
            if not all(isinstance(value, str) for value in (dia, apertura, cierre)):
                raise InvalidPayload("Cada horario debe incluir día, hora de apertura y hora de cierre.")
            dia, apertura, cierre = dia.strip(), apertura.strip(), cierre.strip()
            if not dia or not apertura or not cierre:
                raise InvalidPayload("Cada horario debe incluir día, hora de apertura y hora de cierre.")
            if dia in horarios_nuevos:
                raise InvalidPayload(f"Solo puede registrar un horario por día ({dia}).")
            horarios_nuevos[dia] = {"horaApertura": apertura, "horaCierre": cierre}

    key = {
        "nombreH": (body.get("nombreH") or "").strip(),
        "nombreP": (body.get("nombreP") or "").strip(),
        "nombreM": (body.get("nombreM") or "").strip(),
        "nombreE": (body.get("nombreE") or "").strip(),
    }

    # Una sola transaccion: actualizacion + categorias + horarios.
    with db.transaction() as conn:
        with conn.cursor() as cur:
            cur.execute(
                """
                BEGIN
                  sp_actualizar_hito(
                    p_nombreH         => :nombreH,
                    p_nombreP         => :nombreP,
                    p_nombreM         => :nombreM,
                    p_nombreE         => :nombreE,
                    p_estadoOperativo => :estadoOperativo,
                    p_libreAcceso     => :libreAcceso,
                    p_latitud         => :latitud,
                    p_longitud        => :longitud,
                    p_elevacion       => :elevacion
                  );
                END;
                """,
                {
                    **key,
                    "estadoOperativo": body.get("estadoOperativo") or None,
                    "libreAcceso": body.get("libreAcceso") or None,
                    "latitud": lat_val,
                    "longitud": lon_val,
                    "elevacion": elev_val,
                },
            )

            if "categorias" in body and isinstance(body["categorias"], list) and body["categorias"]:
                nuevas = [c.strip() for c in body["categorias"] if isinstance(c, str) and c.strip()]
                nuevas = list(dict.fromkeys(nuevas))
                if not nuevas:
                    raise InvalidPayload("Debe indicar al menos una categoria valida.")
                cur.execute(
                    "SELECT nombreC FROM Pertenece WHERE nombreH = :nombreH AND nombreP = :nombreP "
                    "AND nombreM = :nombreM AND nombreE = :nombreE",
                    key,
                )
                actuales = {row[0] for row in cur.fetchall()}
                # Insertar las nuevas antes de borrar evita que
                # trg_pertenece_min_categoria vea el hito con 0 categorias.
                for cat in nuevas:
                    if cat not in actuales:
                        cur.execute(
                            "INSERT INTO Pertenece (nombreH, nombreP, nombreM, nombreE, nombreC) "
                            "VALUES (:nombreH, :nombreP, :nombreM, :nombreE, :nombreC)",
                            {**key, "nombreC": cat},
                        )
                for cat in actuales.difference(nuevas):
                    cur.execute(
                        "DELETE FROM Pertenece WHERE nombreH = :nombreH AND nombreP = :nombreP "
                        "AND nombreM = :nombreM AND nombreE = :nombreE AND nombreC = :nombreC",
                        {**key, "nombreC": cat},
                    )

            cur.execute(
                "SELECT libreAcceso FROM Hito "
                "WHERE nombreH = :nombreH AND nombreP = :nombreP "
                "AND nombreM = :nombreM AND nombreE = :nombreE",
                key,
            )
            libre_acceso = cur.fetchone()[0]

            if libre_acceso == "S":
                if horarios_nuevos:
                    raise InvalidPayload("Un hito de libre acceso no debe tener horarios.")
                cur.execute(
                    "DELETE FROM Horario WHERE nombreH = :nombreH AND nombreP = :nombreP "
                    "AND nombreM = :nombreM AND nombreE = :nombreE",
                    key,
                )
            elif horarios_nuevos is not None:
                if not horarios_nuevos:
                    raise InvalidPayload("Todo hito que no es de libre acceso debe mantener al menos un horario.")

                cur.execute(
                    "SELECT dia FROM Horario WHERE nombreH = :nombreH AND nombreP = :nombreP "
                    "AND nombreM = :nombreM AND nombreE = :nombreE",
                    key,
                )
                horarios_actuales = {row[0] for row in cur.fetchall()}

                for dia, horario in horarios_nuevos.items():
                    binds = {**key, "dia": dia, **horario}
                    if dia in horarios_actuales:
                        cur.execute(
                            "UPDATE Horario SET horaApertura = :horaApertura, horaCierre = :horaCierre "
                            "WHERE nombreH = :nombreH AND nombreP = :nombreP "
                            "AND nombreM = :nombreM AND nombreE = :nombreE AND dia = :dia",
                            binds,
                        )
                    else:
                        cur.execute(
                            "INSERT INTO Horario (dia, horaApertura, horaCierre, nombreH, nombreP, nombreM, nombreE) "
                            "VALUES (:dia, :horaApertura, :horaCierre, :nombreH, :nombreP, :nombreM, :nombreE)",
                            binds,
                        )

                for dia in horarios_actuales.difference(horarios_nuevos):
                    cur.execute(
                        "DELETE FROM Horario WHERE nombreH = :nombreH AND nombreP = :nombreP "
                        "AND nombreM = :nombreM AND nombreE = :nombreE AND dia = :dia",
                        {**key, "dia": dia},
                    )
            elif libre_acceso == "N":
                cur.execute(
                    "SELECT COUNT(*) FROM Horario WHERE nombreH = :nombreH AND nombreP = :nombreP "
                    "AND nombreM = :nombreM AND nombreE = :nombreE",
                    key,
                )
                if cur.fetchone()[0] == 0:
                    raise InvalidPayload("Todo hito que no es de libre acceso debe mantener al menos un horario.")

    return jsonify({"message": "Hito actualizado correctamente."})


@bp.delete("")
def eliminar_o_baja_hito():
    key = {
        "nombreH": request.args.get("nombreH", ""),
        "nombreP": request.args.get("nombreP", ""),
        "nombreM": request.args.get("nombreM", ""),
        "nombreE": request.args.get("nombreE", ""),
    }
    db.execute(
        """
        BEGIN
          sp_eliminar_o_baja_hito(
            p_nombreH => :nombreH,
            p_nombreP => :nombreP,
            p_nombreM => :nombreM,
            p_nombreE => :nombreE
          );
        END;
        """,
        key,
    )
    return jsonify({"message": "Operación de baja/eliminación ejecutada según política de rutas."})