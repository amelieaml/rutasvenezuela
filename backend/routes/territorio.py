from flask import Blueprint, jsonify, request
from backend.db import db
from backend.validation import InvalidPayload

bp = Blueprint("territorio", __name__, url_prefix="/api/territorio")


@bp.get("/arbol")
def get_arbol_territorial():
    estados = db.query(
        """
        SELECT e.nombreE AS "nombreE",
               (SELECT COUNT(*) FROM Municipio m WHERE m.nombreE = e.nombreE) AS "hijos"
        FROM Estado e
        ORDER BY e.nombreE
        """
    )
    municipios = db.query(
        """
        SELECT m.nombreM AS "nombreM",
               m.nombreE AS "nombreE",
               (SELECT COUNT(*) FROM Parroquia p WHERE p.nombreM = m.nombreM AND p.nombreE = m.nombreE) AS "hijos"
        FROM Municipio m
        ORDER BY m.nombreE, m.nombreM
        """
    )
    parroquias = db.query(
        """
        SELECT p.nombreP AS "nombreP",
               p.nombreM AS "nombreM",
               p.nombreE AS "nombreE",
               (SELECT COUNT(*) FROM Hito h WHERE h.nombreP = p.nombreP AND h.nombreM = p.nombreM AND h.nombreE = p.nombreE) AS "hijos"
        FROM Parroquia p
        ORDER BY p.nombreE, p.nombreM, p.nombreP
        """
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
    actual = (body.get("actual") or "").strip()
    nuevo = (body.get("nuevo") or "").strip()
    if not actual or not nuevo:
        raise InvalidPayload("Debe indicar el nombre actual y el nuevo nombre del estado.")
    if actual == nuevo:
        return jsonify({"message": "Estado actualizado correctamente."})
    deps = db.query(
        "SELECT COUNT(*) AS N FROM Municipio WHERE nombreE = :actual",
        {"actual": actual},
    )
    n = int(deps[0]["N"]) if deps else 0
    if n > 0:
        return jsonify(
            {
                "statusCode": 409,
                "message": f"No se puede renombrar: el estado tiene {n} municipio(s) dependiente(s).",
            }
        ), 409
    db.execute(
        "UPDATE Estado SET nombreE = :nuevo WHERE nombreE = :actual",
        {"nuevo": nuevo, "actual": actual},
    )
    return jsonify({"message": "Estado actualizado correctamente."})


@bp.patch("/municipio")
def renombrar_municipio():
    body = request.get_json(force=True) or {}
    actual = (body.get("actual") or "").strip()
    nuevo = (body.get("nuevo") or "").strip()
    nombre_e = (body.get("nombreE") or "").strip()
    if not actual or not nuevo or not nombre_e:
        raise InvalidPayload("Debe indicar el estado, el nombre actual y el nuevo nombre del municipio.")
    if actual == nuevo:
        return jsonify({"message": "Municipio actualizado correctamente."})
    deps = db.query(
        "SELECT COUNT(*) AS N FROM Parroquia WHERE nombreM = :actual AND nombreE = :nombreE",
        {"actual": actual, "nombreE": nombre_e},
    )
    n = int(deps[0]["N"]) if deps else 0
    if n > 0:
        return jsonify(
            {
                "statusCode": 409,
                "message": f"No se puede renombrar: el municipio tiene {n} parroquia(s) dependiente(s).",
            }
        ), 409
    db.execute(
        "UPDATE Municipio SET nombreM = :nuevo WHERE nombreM = :actual AND nombreE = :nombreE",
        {"nuevo": nuevo, "actual": actual, "nombreE": nombre_e},
    )
    return jsonify({"message": "Municipio actualizado correctamente."})


@bp.patch("/parroquia")
def renombrar_parroquia():
    body = request.get_json(force=True) or {}
    actual = (body.get("actual") or "").strip()
    nuevo = (body.get("nuevo") or "").strip()
    nombre_m = (body.get("nombreM") or "").strip()
    nombre_e = (body.get("nombreE") or "").strip()
    if not actual or not nuevo or not nombre_m or not nombre_e:
        raise InvalidPayload("Debe indicar estado, municipio, nombre actual y nuevo nombre de la parroquia.")
    if actual == nuevo:
        return jsonify({"message": "Parroquia actualizada correctamente."})
    deps = db.query(
        "SELECT COUNT(*) AS N FROM Hito WHERE nombreP = :actual AND nombreM = :nombreM AND nombreE = :nombreE",
        {"actual": actual, "nombreM": nombre_m, "nombreE": nombre_e},
    )
    n = int(deps[0]["N"]) if deps else 0
    if n > 0:
        return jsonify(
            {
                "statusCode": 409,
                "message": f"No se puede renombrar: la parroquia tiene {n} hito(s) dependiente(s).",
            }
        ), 409
    db.execute(
        "UPDATE Parroquia SET nombreP = :nuevo "
        "WHERE nombreP = :actual AND nombreM = :nombreM AND nombreE = :nombreE",
        {"nuevo": nuevo, "actual": actual, "nombreM": nombre_m, "nombreE": nombre_e},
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
    nombre_c = (body.get("nombreC") or "").strip()
    if not nombre_c:
        raise InvalidPayload("Debe indicar el nombre de la categoría.")
    db.execute(
        "INSERT INTO Categoria (nombreC) VALUES (:nombreC)",
        {"nombreC": nombre_c},
    )
    return jsonify({"message": "Categoría creada correctamente."})


@bp.patch("/categorias")
def actualizar_categoria():
    body = request.get_json(force=True) or {}
    actual = (body.get("actual") or "").strip()
    nuevo = (body.get("nuevo") or "").strip()
    if not actual or not nuevo:
        raise InvalidPayload("Debe indicar el nombre actual y el nuevo nombre de la categoría.")
    if actual == nuevo:
        return jsonify({"message": "Categoría actualizada correctamente."})

    # Oracle no soporta ON UPDATE CASCADE; insertamos el nuevo nombre,
    # reasignamos Pertenece y eliminamos el nombre anterior en una transaccion.
    with db.transaction() as conn:
        with conn.cursor() as cur:
            cur.execute("SELECT COUNT(*) FROM Categoria WHERE nombreC = :actual", {"actual": actual})
            if cur.fetchone()[0] == 0:
                return jsonify({"statusCode": 404, "message": "Categoría no encontrada."}), 404
            cur.execute("INSERT INTO Categoria (nombreC) VALUES (:nuevo)", {"nuevo": nuevo})
            cur.execute(
                "UPDATE Pertenece SET nombreC = :nuevo WHERE nombreC = :actual",
                {"nuevo": nuevo, "actual": actual},
            )
            cur.execute("DELETE FROM Categoria WHERE nombreC = :actual", {"actual": actual})
    return jsonify({"message": "Categoría actualizada correctamente."})