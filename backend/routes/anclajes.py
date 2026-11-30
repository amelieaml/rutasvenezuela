from flask import Blueprint, jsonify, request
from backend.db import db

bp = Blueprint("anclajes", __name__, url_prefix="/api/anclajes")


@bp.get("")
def listar_anclajes():
    search = request.args.get("search")
    conds = []
    binds = {}
    if search:
        conds.append(
            "(LOWER(pa.nombreH) LIKE :q OR LOWER(pa.codRecurso3D) LIKE :q "
            "OR TO_CHAR(pa.idAnclaje) LIKE :q)"
        )
        binds["q"] = f"%{search.lower()}%"
    where = f"WHERE {' AND '.join(conds)}" if conds else ""

    rows = db.query(
        f"""
        SELECT pa.idAnclaje AS "idAnclaje",
               pa.escalaVisualizacion AS "escalaVisualizacion",
               pa.rotacion AS "rotacion",
               pa.azimut AS "azimut",
               pa.latitud AS "latitud",
               pa.longitud AS "longitud",
               pa.altitud AS "altitud",
               pa.inclinacion AS "inclinacion",
               pa.radio AS "radio",
               pa.codRecurso3D AS "codRecurso3D",
               pa.nombreH AS "nombreH",
               pa.nombreP AS "nombreP",
               pa.nombreM AS "nombreM",
               pa.nombreE AS "nombreE",
               h.estadoOperativo AS "estadoHito"
        FROM PuntoAnclaje pa
        JOIN Hito h
          ON h.nombreH = pa.nombreH AND h.nombreP = pa.nombreP
         AND h.nombreM = pa.nombreM AND h.nombreE = pa.nombreE
        {where}
        ORDER BY pa.idAnclaje
        """,
        binds,
    )
    return jsonify(rows)


@bp.get("/cercanos")
def buscar_anclajes_cercanos():
    lat = float(request.args.get("lat", "10.5061"))
    lon = float(request.args.get("lon", "-66.9146"))
    elev = float(request.args.get("elev", "920"))
    radio_busqueda = float(request.args.get("radio", "500000"))

    rows = db.query(
        """
        SELECT pa.idAnclaje AS "idAnclaje",
               pa.escalaVisualizacion AS "escalaVisualizacion",
               pa.rotacion AS "rotacion",
               pa.azimut AS "azimut",
               pa.latitud AS "latitud",
               pa.longitud AS "longitud",
               pa.altitud AS "altitud",
               pa.inclinacion AS "inclinacion",
               pa.radio AS "radio",
               pa.codRecurso3D AS "codRecurso3D",
               pa.nombreH AS "nombreH",
               pa.nombreP AS "nombreP",
               pa.nombreM AS "nombreM",
               pa.nombreE AS "nombreE",
               h.estadoOperativo AS "estadoHito",
               fn_distancia_3d(:lat, :lon, :elev, pa.latitud, pa.longitud, pa.altitud) AS "distanciaM"
        FROM PuntoAnclaje pa
        JOIN Hito h
          ON h.nombreH = pa.nombreH AND h.nombreP = pa.nombreP
         AND h.nombreM = pa.nombreM AND h.nombreE = pa.nombreE
        WHERE fn_distancia_3d(:lat, :lon, :elev, pa.latitud, pa.longitud, pa.altitud) <= :radioBusqueda
        ORDER BY fn_distancia_3d(:lat, :lon, :elev, pa.latitud, pa.longitud, pa.altitud) ASC
        """,
        {"lat": lat, "lon": lon, "elev": elev, "radioBusqueda": radio_busqueda},
    )
    return jsonify(rows)


@bp.post("")
def registrar_anclaje():
    body = request.get_json(force=True) or {}
    db.execute(
        """
        INSERT INTO PuntoAnclaje (
          escalaVisualizacion, rotacion, azimut, latitud, longitud,
          altitud, inclinacion, radio, codRecurso3D,
          nombreH, nombreP, nombreM, nombreE
        ) VALUES (
          :escalaVisualizacion, :rotacion, :azimut, :latitud, :longitud,
          :altitud, :inclinacion, :radio, :codRecurso3D,
          :nombreH, :nombreP, :nombreM, :nombreE
        )
        """,
        {
            "escalaVisualizacion": float(body.get("escalaVisualizacion", 1.0)),
            "rotacion": float(body.get("rotacion", 0.0)),
            "azimut": float(body.get("azimut", 0.0)),
            "latitud": float(body.get("latitud")),
            "longitud": float(body.get("longitud")),
            "altitud": float(body.get("altitud", 0.0)),
            "inclinacion": float(body.get("inclinacion", 0.0)),
            "radio": float(body.get("radio", 50.0)),
            "codRecurso3D": (body.get("codRecurso3D") or "").strip(),
            "nombreH": (body.get("nombreH") or "").strip(),
            "nombreP": (body.get("nombreP") or "").strip(),
            "nombreM": (body.get("nombreM") or "").strip(),
            "nombreE": (body.get("nombreE") or "").strip(),
        },
    )
    return jsonify({"message": "Punto de anclaje RA registrado correctamente."})


@bp.put("/<int:id_anclaje>")
def actualizar_anclaje(id_anclaje: int):
    body = request.get_json(force=True) or {}
    db.execute(
        """
        BEGIN
          sp_actualizar_anclaje(
            p_idAnclaje           => :idAnclaje,
            p_escalaVisualizacion => :escalaVisualizacion,
            p_rotacion            => :rotacion,
            p_azimut              => :azimut,
            p_inclinacion         => :inclinacion,
            p_radio               => :radio,
            p_codRecurso3D        => :codRecurso3D
          );
        END;
        """,
        {
            "idAnclaje": id_anclaje,
            "escalaVisualizacion": float(body["escalaVisualizacion"]) if body.get("escalaVisualizacion") not in (None, "") else None,
            "rotacion": float(body["rotacion"]) if body.get("rotacion") not in (None, "") else None,
            "azimut": float(body["azimut"]) if body.get("azimut") not in (None, "") else None,
            "inclinacion": float(body["inclinacion"]) if body.get("inclinacion") not in (None, "") else None,
            "radio": float(body["radio"]) if body.get("radio") not in (None, "") else None,
            "codRecurso3D": body.get("codRecurso3D") or None,
        },
    )
    return jsonify({"message": "Parámetros de anclaje RA actualizados correctamente."})


@bp.delete("/<int:id_anclaje>")
def eliminar_anclaje(id_anclaje: int):
    db.execute("DELETE FROM PuntoAnclaje WHERE idAnclaje = :idAnclaje", {"idAnclaje": id_anclaje})
    return jsonify({"message": "Punto de anclaje RA eliminado correctamente."})