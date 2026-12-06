from flask import Blueprint, jsonify, request
from backend.db import db

bp = Blueprint("catalogos", __name__, url_prefix="/api/catalogos")


@bp.get("/estados")
def get_estados():
    rows = db.query('SELECT nombreE AS "nombreE" FROM Estado ORDER BY nombreE')
    return jsonify(rows)


@bp.get("/municipios")
def get_municipios():
    nombre_e = request.args.get("nombreE")
    if nombre_e:
        rows = db.query(
            'SELECT nombreM AS "nombreM", nombreE AS "nombreE" '
            "FROM Municipio WHERE nombreE = :nombreE ORDER BY nombreM",
            {"nombreE": nombre_e},
        )
        return jsonify(rows)
    rows = db.query(
        'SELECT nombreM AS "nombreM", nombreE AS "nombreE" FROM Municipio ORDER BY nombreE, nombreM'
    )
    return jsonify(rows)


@bp.get("/hitos")
def get_hitos():
    nombre_e = request.args.get("nombreE")
    nombre_m = request.args.get("nombreM")
    search = request.args.get("search")

    conds = []
    binds = {}
    if nombre_e:
        conds.append("h.nombreE = :nombreE")
        binds["nombreE"] = nombre_e
    if nombre_m:
        conds.append("h.nombreM = :nombreM")
        binds["nombreM"] = nombre_m
    if search:
        conds.append("(LOWER(h.nombreH) LIKE :q OR LOWER(h.nombreP) LIKE :q OR LOWER(h.nombreM) LIKE :q)")
        binds["q"] = f"%{search.lower()}%"

    where = f"WHERE {' AND '.join(conds)}" if conds else ""
    rows = db.query(
        f"""
        SELECT h.nombreH AS "nombreH",
               h.nombreP AS "nombreP",
               h.nombreM AS "nombreM",
               h.nombreE AS "nombreE",
               h.estadoOperativo AS "estadoOperativo",
               h.libreAcceso AS "libreAcceso",
               h.latitud AS "latitud",
               h.longitud AS "longitud",
               h.elevacion AS "elevacion"
        FROM Hito h
        {where}
        ORDER BY h.nombreE, h.nombreM, h.nombreH
        """,
        binds,
    )
    return jsonify(rows)


@bp.get("/hitos/detalle")
def get_hito_detalle():
    nombre_h = request.args.get("nombreH", "")
    nombre_p = request.args.get("nombreP", "")
    nombre_m = request.args.get("nombreM", "")
    nombre_e = request.args.get("nombreE", "")
    key = {"nombreH": nombre_h, "nombreP": nombre_p, "nombreM": nombre_m, "nombreE": nombre_e}

    rows = db.query(
        """
        SELECT nombreH AS "nombreH",
               nombreP AS "nombreP",
               nombreM AS "nombreM",
               nombreE AS "nombreE",
               estadoOperativo AS "estadoOperativo",
               libreAcceso AS "libreAcceso",
               latitud AS "latitud",
               longitud AS "longitud",
               elevacion AS "elevacion"
        FROM Hito
        WHERE nombreH = :nombreH AND nombreP = :nombreP AND nombreM = :nombreM AND nombreE = :nombreE
        """,
        key,
    )
    if not rows:
        return jsonify({"statusCode": 404, "message": "Hito no encontrado."}), 404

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
               p.frecuencia AS "frecuencia",
               fn_tiempo_llegada_parada(p.codPT, 1) AS "tiempoEstimadoMin"
        FROM AllegadaA a
        JOIN ParadaTransporte p ON p.codPT = a.codPT
        WHERE a.nombreH = :nombreH AND a.nombreP = :nombreP AND a.nombreMH = :nombreM AND a.nombreEH = :nombreE
        ORDER BY p.nombrePT
        """,
        key,
    )

    incidencias = db.query(
        """
        SELECT numReporte AS "numReporte",
               descripcion AS "descripcion",
               TO_CHAR(fechaDeteccion, 'YYYY-MM-DD') AS "fechaDeteccion",
               horaDeteccion AS "horaDeteccion",
               TO_CHAR(fechaEstimadaResolucion, 'YYYY-MM-DD') AS "fechaEstimadaResolucion",
               nivelSeveridad AS "nivelSeveridad",
               estadoOperativo AS "estadoOperativo"
        FROM Incidencia
        WHERE nombreH = :nombreH AND nombreP = :nombreP AND nombreMH = :nombreM AND nombreEH = :nombreE
          AND estadoOperativo IN ('preliminar', 'activo')
        ORDER BY numReporte DESC
        """,
        key,
    )

    return jsonify({"hito": rows[0], "rutas": rutas, "paradas": paradas, "incidencias": incidencias})


@bp.get("/guias")
def get_guias():
    rows = db.query(
        """
        SELECT codLicencia AS "codLicencia",
               nroRegistro AS "nroRegistro",
               acreditacion AS "acreditacion",
               anosTrayectoria AS "anosTrayectoria",
               tarifa AS "tarifa",
               zona AS "zona",
               idUsuario AS "idUsuario"
        FROM Guia
        ORDER BY codLicencia, nroRegistro
        """
    )
    return jsonify(rows)


@bp.get("/actores")
def get_actores():
    visitantes = db.query(
        """
        SELECT docIdentidad AS "docIdentidad",
               nombres || ' ' || apellidos AS "nombreCompleto",
               idUsuario AS "idUsuario"
        FROM Visitante
        ORDER BY idUsuario
        """
    )
    guias = db.query(
        """
        SELECT codLicencia AS "codLicencia",
               nroRegistro AS "nroRegistro",
               acreditacion AS "acreditacion",
               anosTrayectoria AS "anosTrayectoria",
               tarifa AS "tarifa",
               zona AS "zona",
               idUsuario AS "idUsuario"
        FROM Guia
        ORDER BY idUsuario
        """
    )
    comercios = db.query(
        """
        SELECT rifJ AS "rifJ",
               razonSocial AS "razonSocial",
               categoria AS "categoria",
               idUsuario AS "idUsuario"
        FROM Comercio
        ORDER BY idUsuario
        """
    )
    instituciones = db.query(
        """
        SELECT rifI AS "rifI",
               denomOf AS "denomOf",
               nivelTerritorial AS "nivelTerritorial",
               nomFuncionario AS "nomFuncionario",
               idUsuario AS "idUsuario"
        FROM Institucion
        ORDER BY idUsuario
        """
    )
    comercios = []
    try:
        comercios = db.query(
            """
            SELECT rifJ AS "rifJ",
                   razonSocial AS "razonSocial",
                   categoria AS "categoria",
                   idUsuario AS "idUsuario"
            FROM Comercio
            ORDER BY idUsuario
            """
        )
    except Exception:
        pass
    otros = db.query(
        """
        SELECT u.id AS "idUsuario"
        FROM Usuario u
        WHERE NOT EXISTS (SELECT 1 FROM Visitante v WHERE v.idUsuario = u.id)
          AND NOT EXISTS (SELECT 1 FROM Guia g WHERE g.idUsuario = u.id)
          AND NOT EXISTS (SELECT 1 FROM Comercio c WHERE c.idUsuario = u.id)
          AND NOT EXISTS (SELECT 1 FROM Institucion i WHERE i.idUsuario = u.id)
          AND NOT EXISTS (SELECT 1 FROM Comercio c WHERE c.idUsuario = u.id)
        ORDER BY u.id
        """
    )
    return jsonify(
        {
            "visitantes": visitantes,
            "guias": guias,
            "instituciones": instituciones,
            "comercios": comercios,
            "otros": otros,
        }
    )
