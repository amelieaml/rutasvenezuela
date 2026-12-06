import os
import time

from flask import Blueprint, jsonify, request
from werkzeug.utils import secure_filename

from backend.db import db
from backend.validation import InvalidPayload, parse_float

bp = Blueprint("anclajes", __name__, url_prefix="/api/anclajes")

ALLOWED_MODEL_EXTS = {".glb", ".gltf"}
MAX_MODEL_BYTES = 20 * 1024 * 1024


@bp.post("/modelo")
def subir_modelo_3d():
    archivo = request.files.get("archivo")
    if not archivo or not archivo.filename:
        raise InvalidPayload("Debe seleccionar un archivo de modelo 3D (.glb o .gltf).")

    filename = secure_filename(archivo.filename)
    ext = os.path.splitext(filename)[1].lower()
    if ext not in ALLOWED_MODEL_EXTS:
        raise InvalidPayload("El modelo 3D debe ser .glb o .gltf.")

    archivo.stream.seek(0, os.SEEK_END)
    size = archivo.stream.tell()
    archivo.stream.seek(0)
    if size > MAX_MODEL_BYTES:
        raise InvalidPayload("El modelo 3D no puede superar 20 MB.")

    models_dir = os.path.join(os.getcwd(), "public", "assets", "models")
    os.makedirs(models_dir, exist_ok=True)

    dest = os.path.join(models_dir, filename)
    if os.path.exists(dest):
        stem = os.path.splitext(filename)[0]
        filename = f"{stem}_{int(time.time())}{ext}"
        dest = os.path.join(models_dir, filename)

    archivo.save(dest)
    return jsonify({"codRecurso3D": filename})


def _modelo_url(cod_recurso):
    if not cod_recurso:
        return None
    candidate = os.path.join(os.getcwd(), "public", "assets", "models", str(cod_recurso))
    if os.path.isfile(candidate):
        return f"/assets/models/{cod_recurso}"
    return None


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
               h.estadoOperativo AS "estadoHito",
               h.elevacion AS "elevacionHito",
               h.libreAcceso AS "libreAcceso",
               (
                 SELECT LISTAGG(p.nombreC, ', ') WITHIN GROUP (ORDER BY p.nombreC)
                 FROM Pertenece p
                 WHERE p.nombreH = h.nombreH AND p.nombreP = h.nombreP
                   AND p.nombreM = h.nombreM AND p.nombreE = h.nombreE
               ) AS "categorias"
        FROM PuntoAnclaje pa
        JOIN Hito h
          ON h.nombreH = pa.nombreH AND h.nombreP = pa.nombreP
         AND h.nombreM = pa.nombreM AND h.nombreE = pa.nombreE
        {where}
        ORDER BY pa.idAnclaje
        """,
        binds,
    )
    for r in rows:
        r["modeloUrl"] = _modelo_url(r.get("codRecurso3D"))
    return jsonify(rows)


@bp.get("/cercanos")
def buscar_anclajes_cercanos():
    lat = parse_float(request.args.get("lat"), "lat", default=10.5061)
    lon = parse_float(request.args.get("lon"), "lon", default=-66.9146)
    elev = parse_float(request.args.get("elev"), "elev", default=2.0)
    radio_busqueda = parse_float(request.args.get("radio"), "radio", default=5000.0)
    ignorar_elev = 1 if request.args.get("ignorarElev") in ("1", "true", "S") else 0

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
               h.elevacion AS "elevacionHito",
               h.libreAcceso AS "libreAcceso",
               (
                 SELECT LISTAGG(p.nombreC, ', ') WITHIN GROUP (ORDER BY p.nombreC)
                 FROM Pertenece p
                 WHERE p.nombreH = h.nombreH AND p.nombreP = h.nombreP
                   AND p.nombreM = h.nombreM AND p.nombreE = h.nombreE
               ) AS "categorias",
               fn_distancia_3d(
                 :lat,
                 :lon,
                 CASE
                   WHEN :ignorarElev = 1 THEN pa.altitud
                   WHEN ABS(:elev) > 50 AND pa.altitud <= 50 THEN 1.7
                   ELSE :elev
                 END,
                 pa.latitud,
                 pa.longitud,
                 pa.altitud
               ) AS "distanciaM"
        FROM PuntoAnclaje pa
        JOIN Hito h
          ON h.nombreH = pa.nombreH AND h.nombreP = pa.nombreP
         AND h.nombreM = pa.nombreM AND h.nombreE = pa.nombreE
        WHERE fn_distancia_3d(
                :lat,
                :lon,
                CASE
                  WHEN :ignorarElev = 1 THEN pa.altitud
                  WHEN ABS(:elev) > 50 AND pa.altitud <= 50 THEN 1.7
                  ELSE :elev
                END,
                pa.latitud,
                pa.longitud,
                pa.altitud
              ) <= :radioBusqueda
        ORDER BY "distanciaM" ASC, pa.idAnclaje ASC
        """,
        {
            "lat": lat,
            "lon": lon,
            "elev": elev,
            "ignorarElev": ignorar_elev,
            "radioBusqueda": radio_busqueda,
        },
    )
    for r in rows:
        r["modeloUrl"] = _modelo_url(r.get("codRecurso3D"))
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
            "escalaVisualizacion": parse_float(body.get("escalaVisualizacion"), "escalaVisualizacion", default=1.0),
            "rotacion": parse_float(body.get("rotacion"), "rotacion", default=0.0),
            "azimut": parse_float(body.get("azimut"), "azimut", default=0.0),
            "latitud": parse_float(body.get("latitud"), "latitud", required=True),
            "longitud": parse_float(body.get("longitud"), "longitud", required=True),
            "altitud": parse_float(body.get("altitud"), "altitud", default=0.0),
            "inclinacion": parse_float(body.get("inclinacion"), "inclinacion", default=0.0),
            "radio": parse_float(body.get("radio"), "radio", default=50.0),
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
            "escalaVisualizacion": parse_float(body.get("escalaVisualizacion"), "escalaVisualizacion"),
            "rotacion": parse_float(body.get("rotacion"), "rotacion"),
            "azimut": parse_float(body.get("azimut"), "azimut"),
            "inclinacion": parse_float(body.get("inclinacion"), "inclinacion"),
            "radio": parse_float(body.get("radio"), "radio"),
            "codRecurso3D": body.get("codRecurso3D") or None,
        },
    )
    return jsonify({"message": "Parámetros de anclaje RA actualizados correctamente."})


@bp.delete("/<int:id_anclaje>")
def eliminar_anclaje(id_anclaje: int):
    db.execute("DELETE FROM PuntoAnclaje WHERE idAnclaje = :idAnclaje", {"idAnclaje": id_anclaje})
    return jsonify({"message": "Punto de anclaje RA eliminado correctamente."})