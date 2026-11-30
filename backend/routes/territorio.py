from flask import Blueprint, jsonify, request
from backend.db import db

bp = Blueprint("territorio", __name__, url_prefix="/api/territorio")


@bp.get("/arbol")
def get_arbol_territorial():
    estados = db.query('SELECT nombreE AS "nombreE" FROM Estado ORDER BY nombreE')
    municipios = db.query(
        'SELECT nombreM AS "nombreM", nombreE AS "nombreE" FROM Municipio ORDER BY nombreE, nombreM'
    )
    parroquias = db.query(
        'SELECT nombreP AS "nombreP", nombreM AS "nombreM", nombreE AS "nombreE" '
        "FROM Parroquia ORDER BY nombreE, nombreM, nombreP"
    )
    return jsonify({"estados": estados, "municipios": municipios, "parroquias": parroquias})


@bp.get("/parroquias")
def get_parroquias():
    nombre_e = request.args.get("nombreE")
    nombre_m = request.args.get("nombreM")
    conds = []
    binds = {}
    if nombre_e:
        conds.append("nombreE = :nombreE")
        binds["nombreE"] = nombre_e
    if nombre_m:
        conds.append("nombreM = :nombreM")
        binds["nombreM"] = nombre_m
    where = f"WHERE {' AND '.join(conds)}" if conds else ""
    rows = db.query(
        f'SELECT nombreP AS "nombreP", nombreM AS "nombreM", nombreE AS "nombreE" '
        f"FROM Parroquia {where} ORDER BY nombreE, nombreM, nombreP",
        binds,
    )
    return jsonify(rows)


@bp.post("")
def registrar_territorio():
    body = request.get_json(force=True) or {}
    db.execute(
        """
        BEGIN
          sp_registrar_territorio(
            p_nombreE => :nombreE,
            p_nombreM => :nombreM,
            p_nombreP => :nombreP
          );
        END;
        """,
        {
            "nombreE": (body.get("nombreE") or "").strip(),
            "nombreM": (body.get("nombreM") or "").strip(),
            "nombreP": (body.get("nombreP") or "").strip(),
        },
    )
    return jsonify({"message": "Unidad territorial registrada correctamente."})


@bp.patch("/estado")
def renombrar_estado():
    body = request.get_json(force=True) or {}
    db.execute(
        "UPDATE Estado SET nombreE = :nuevo WHERE nombreE = :actual",
        {"nuevo": (body.get("nuevo") or "").strip(), "actual": (body.get("actual") or "").strip()},
    )
    return jsonify({"message": "Estado actualizado correctamente."})


@bp.patch("/municipio")
def renombrar_municipio():
    body = request.get_json(force=True) or {}
    db.execute(
        "UPDATE Municipio SET nombreM = :nuevo WHERE nombreM = :actual AND nombreE = :nombreE",
        {
            "nuevo": (body.get("nuevo") or "").strip(),
            "actual": (body.get("actual") or "").strip(),
            "nombreE": (body.get("nombreE") or "").strip(),
        },
    )
    return jsonify({"message": "Municipio actualizado correctamente."})


@bp.patch("/parroquia")
def renombrar_parroquia():
    body = request.get_json(force=True) or {}
    db.execute(
        "UPDATE Parroquia SET nombreP = :nuevo "
        "WHERE nombreP = :actual AND nombreM = :nombreM AND nombreE = :nombreE",
        {
            "nuevo": (body.get("nuevo") or "").strip(),
            "actual": (body.get("actual") or "").strip(),
            "nombreM": (body.get("nombreM") or "").strip(),
            "nombreE": (body.get("nombreE") or "").strip(),
        },
    )
    return jsonify({"message": "Parroquia actualizada correctamente."})


# ======================== CATEGORIAS ========================

@bp.get("/categorias")
def listar_categorias():
    rows = db.query('SELECT nombreC AS "nombreC" FROM Categoria ORDER BY nombreC')
    return jsonify(rows)


@bp.post("/categorias")
def crear_categoria():
    body = request.get_json(force=True) or {}
    db.execute(
        "INSERT INTO Categoria (nombreC) VALUES (:nombreC)",
        {"nombreC": (body.get("nombreC") or "").strip()},
    )
    return jsonify({"message": "Categoría creada correctamente."})


@bp.patch("/categorias")
def actualizar_categoria():
    body = request.get_json(force=True) or {}
    db.execute(
        "UPDATE Categoria SET nombreC = :nuevo WHERE nombreC = :actual",
        {"nuevo": (body.get("nuevo") or "").strip(), "actual": (body.get("actual") or "").strip()},
    )
    return jsonify({"message": "Categoría actualizada correctamente."})