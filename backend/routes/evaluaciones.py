from flask import Blueprint, jsonify, request
import oracledb
from backend.authz import current_actor, log_audit
from backend.db import db
from backend.validation import InvalidPayload, parse_int

bp = Blueprint("evaluaciones", __name__, url_prefix="/api/evaluaciones")


def _require_str(body: dict, key: str, label: str) -> str:
    val = (body.get(key) or "").strip()
    if not val:
        raise InvalidPayload(f"El campo '{label}' es obligatorio.")
    return val


@bp.get("")
def listar_evaluaciones():
    tipo = (request.args.get("tipo") or "").strip().lower()
    doc = (request.args.get("docIdentidad") or "").strip()
    nombre_r = (request.args.get("nombreR") or "").strip()
    nombre_m = (request.args.get("nombreM") or "").strip()
    nombre_e = (request.args.get("nombreE") or "").strip()
    nombre_h = (request.args.get("nombreH") or "").strip()
    nombre_p = (request.args.get("nombreP") or "").strip()
    search = (request.args.get("search") or "").strip()

    conds = []
    binds = {}
    if tipo == "ruta":
        conds.append("ev.nombreR IS NOT NULL")
    elif tipo == "hito":
        conds.append("ev.nombreH IS NOT NULL")
    if doc:
        conds.append("ev.docIdentidad = :doc")
        binds["doc"] = doc
    if nombre_r:
        conds.append("ev.nombreR = :nombreR")
        binds["nombreR"] = nombre_r
        if nombre_m:
            conds.append("ev.nombreM = :nombreM")
            binds["nombreM"] = nombre_m
        if nombre_e:
            conds.append("ev.nombreE = :nombreE")
            binds["nombreE"] = nombre_e
    if nombre_h:
        conds.append("ev.nombreH = :nombreH")
        binds["nombreH"] = nombre_h
        if nombre_p:
            conds.append("ev.nombreP = :nombreP")
            binds["nombreP"] = nombre_p
        if nombre_m:
            conds.append("ev.nombreMH = :nombreMH")
            binds["nombreMH"] = nombre_m
        if nombre_e:
            conds.append("ev.nombreEH = :nombreEH")
            binds["nombreEH"] = nombre_e
    if search:
        conds.append(
            "(LOWER(COALESCE(ev.comentario, '')) LIKE :q OR LOWER(COALESCE(ev.nombreR, '')) LIKE :q "
            "OR LOWER(COALESCE(ev.nombreH, '')) LIKE :q OR LOWER(v.nombres || ' ' || v.apellidos) LIKE :q)"
        )
        binds["q"] = f"%{search.lower()}%"

    where = f"WHERE {' AND '.join(conds)}" if conds else ""
    items = db.query(
        f"""
        SELECT ev.codResena AS "codResena",
               ev.calificacion AS "calificacion",
               ev.indiceSeguridad AS "indiceSeguridad",
               TO_CHAR(ev.fechaEmision, 'YYYY-MM-DD') AS "fechaEmision",
               ev.comentario AS "comentario",
               ev.verificacion AS "verificacion",
               ev.docIdentidad AS "docIdentidad",
               v.nombres || ' ' || v.apellidos AS "nombreVisitante",
               ev.nombreR AS "nombreR",
               ev.nombreM AS "nombreM",
               ev.nombreE AS "nombreE",
               ev.nombreH AS "nombreH",
               ev.nombreP AS "nombreP",
               ev.nombreMH AS "nombreMH",
               ev.nombreEH AS "nombreEH",
               CASE WHEN ev.nombreR IS NOT NULL THEN 'Ruta' ELSE 'Hito' END AS "tipoObjetivo",
               COALESCE(ev.nombreR, ev.nombreH) AS "objetivo"
        FROM Evaluacion ev
        JOIN Visitante v ON v.docIdentidad = ev.docIdentidad
        {where}
        ORDER BY ev.fechaEmision DESC, ev.codResena DESC
        """,
        binds,
    )

    total = len(items)
    prom_cal = round(sum(x["calificacion"] for x in items) / total, 2) if total else None
    prom_seg = round(sum(x["indiceSeguridad"] for x in items) / total, 2) if total else None

    return jsonify(
        {
            "resumen": {
                "total": total,
                "promedioCalificacion": prom_cal,
                "promedioSeguridad": prom_seg,
            },
            "items": items,
        }
    )


@bp.get("/elegibles")
def objetivos_elegibles():
    actor = current_actor() or {}
    doc = (
        actor.get("docIdentidadVis")
        if actor.get("role") == "Visitante"
        else (request.args.get("docIdentidad") or "").strip()
    )
    if not doc:
        return jsonify({"rutas": [], "hitos": []})

    rutas = db.query(
        """
        SELECT DISTINCT rec.nombreR AS "nombreR",
                        rec.nombreM AS "nombreM",
                        rec.nombreE AS "nombreE"
        FROM Recorrido rec
        WHERE rec.docIdentidadVis = :doc AND rec.completado = 'S'
        ORDER BY rec.nombreR
        """,
        {"doc": doc},
    )

    hitos = db.query(
        """
        SELECT nombreH AS "nombreH",
               nombreP AS "nombreP",
               nombreMH AS "nombreM",
               nombreEH AS "nombreE"
        FROM pasaPor
        WHERE docIdentidad = :doc
        UNION
        SELECT scp.nombreH AS "nombreH",
               scp.nombreP AS "nombreP",
               scp.nombreMH AS "nombreM",
               scp.nombreEH AS "nombreE"
        FROM Recorrido rec
        JOIN SeConformaPor scp
          ON scp.nombreR = rec.nombreR AND scp.nombreM = rec.nombreM AND scp.nombreE = rec.nombreE
        WHERE rec.docIdentidadVis = :doc AND rec.completado = 'S'
        ORDER BY 1
        """,
        {"doc": doc},
    )
    return jsonify({"rutas": rutas, "hitos": hitos})


@bp.post("")
def registrar_evaluacion():
    actor = current_actor() or {}
    body = request.get_json(force=True) or {}
    doc = (
        actor.get("docIdentidadVis")
        if actor.get("role") == "Visitante"
        else _require_str(body, "docIdentidad", "docIdentidad")
    )
    calif = parse_int(body.get("calificacion"), "calificacion", required=True)
    seg = parse_int(body.get("indiceSeguridad"), "indiceSeguridad", required=True)
    if not (1 <= calif <= 5) or not (1 <= seg <= 5):
        raise InvalidPayload("La calificación y el índice de seguridad deben estar entre 1 y 5.")

    nombre_r = (body.get("nombreR") or "").strip() or None
    nombre_m = (body.get("nombreM") or "").strip() or None
    nombre_e = (body.get("nombreE") or "").strip() or None

    nombre_h = (body.get("nombreH") or "").strip() or None
    nombre_p = (body.get("nombreP") or "").strip() or None
    nombre_mh = (body.get("nombreMH") or (body.get("nombreM") if nombre_h else None) or "").strip() or None
    nombre_eh = (body.get("nombreEH") or (body.get("nombreE") if nombre_h else None) or "").strip() or None

    es_ruta = nombre_r is not None
    es_hito = nombre_h is not None
    if es_ruta == es_hito:
        raise InvalidPayload("Toda evaluación debe referirse exactamente a una ruta o a un hito (no ambos ni ninguno).")

    with db.transaction() as conn:
        with conn.cursor() as cur:
            if es_ruta:
                if not (nombre_m and nombre_e):
                    raise InvalidPayload("Debe indicar nombreR, nombreM y nombreE de la ruta.")
                cur.execute(
                    """
                    SELECT COUNT(*) FROM Recorrido
                    WHERE docIdentidadVis = :doc AND nombreR = :nr AND nombreM = :nm AND nombreE = :ne
                      AND completado = 'S'
                    """,
                    {"doc": doc, "nr": nombre_r, "nm": nombre_m, "ne": nombre_e},
                )
                if cur.fetchone()[0] == 0:
                    raise InvalidPayload("Solo puedes evaluar una ruta después de completar un recorrido sobre ella.")
                nombre_mh = None
                nombre_eh = None
            else:
                if not (nombre_p and nombre_mh and nombre_eh):
                    raise InvalidPayload("Debe indicar nombreH, nombreP, nombreMH y nombreEH del hito.")
                cur.execute(
                    """
                    SELECT COUNT(*) FROM pasaPor
                    WHERE docIdentidad = :doc AND nombreH = :nh AND nombreP = :np
                      AND nombreMH = :nm AND nombreEH = :ne
                    """,
                    {"doc": doc, "nh": nombre_h, "np": nombre_p, "nm": nombre_mh, "ne": nombre_eh},
                )
                en_pasapor = cur.fetchone()[0] > 0
                if not en_pasapor:
                    cur.execute(
                        """
                        SELECT COUNT(*)
                        FROM Recorrido rec
                        JOIN SeConformaPor scp
                          ON scp.nombreR = rec.nombreR AND scp.nombreM = rec.nombreM AND scp.nombreE = rec.nombreE
                        WHERE rec.docIdentidadVis = :doc AND rec.completado = 'S'
                          AND scp.nombreH = :nh AND scp.nombreP = :np AND scp.nombreMH = :nm AND scp.nombreEH = :ne
                        """,
                        {"doc": doc, "nh": nombre_h, "np": nombre_p, "nm": nombre_mh, "ne": nombre_eh},
                    )
                    if cur.fetchone()[0] == 0:
                        raise InvalidPayload("Solo puedes evaluar un hito después de visitarlo o completar un recorrido que pase por él.")
                    cur.execute(
                        """
                        INSERT INTO pasaPor (docIdentidad, nombreH, nombreP, nombreMH, nombreEH)
                        VALUES (:doc, :nh, :np, :nm, :ne)
                        """,
                        {"doc": doc, "nh": nombre_h, "np": nombre_p, "nm": nombre_mh, "ne": nombre_eh},
                    )
                nombre_m = None
                nombre_e = None

            cod_out = cur.var(oracledb.NUMBER)
            cur.execute(
                """
                INSERT INTO Evaluacion (
                  calificacion, indiceSeguridad, fechaEmision,
                  comentario, verificacion, docIdentidad,
                  nombreR, nombreM, nombreE,
                  nombreH, nombreP, nombreMH, nombreEH
                ) VALUES (
                  :calificacion, :indiceSeguridad, SYSDATE,
                  :comentario, 1, :docIdentidad,
                  :nombreR, :nombreM, :nombreE,
                  :nombreH, :nombreP, :nombreMH, :nombreEH
                )
                RETURNING codResena INTO :codOut
                """,
                {
                    "calificacion": calif,
                    "indiceSeguridad": seg,
                    "comentario": (body.get("comentario") or "").strip() or None,
                    "docIdentidad": doc,
                    "nombreR": nombre_r,
                    "nombreM": nombre_m,
                    "nombreE": nombre_e,
                    "nombreH": nombre_h,
                    "nombreP": nombre_p,
                    "nombreMH": nombre_mh,
                    "nombreEH": nombre_eh,
                    "codOut": cod_out,
                },
            )
            raw_id = cod_out.getvalue()
            next_id = int(raw_id[0] if isinstance(raw_id, list) else raw_id)

    return jsonify({"message": "Evaluación verificada registrada correctamente.", "codResena": next_id})


@bp.put("/<int:cod_resena>")
def editar_evaluacion(cod_resena: int):
    actor = current_actor() or {}
    body = request.get_json(force=True) or {}
    doc = (
        actor.get("docIdentidadVis")
        if actor.get("role") == "Visitante"
        else _require_str(body, "docIdentidad", "docIdentidad")
    )
    calif = parse_int(body.get("calificacion"), "calificacion", required=True)
    seg = parse_int(body.get("indiceSeguridad"), "indiceSeguridad", required=True)
    if not (1 <= calif <= 5) or not (1 <= seg <= 5):
        raise InvalidPayload("La calificación y el índice de seguridad deben estar entre 1 y 5.")

    with db.transaction() as conn:
        with conn.cursor() as cur:
            cur.execute("SELECT docIdentidad FROM Evaluacion WHERE codResena = :cod", {"cod": cod_resena})
            owner_row = cur.fetchone()
            if not owner_row:
                return jsonify({"statusCode": 404, "message": "Evaluación no encontrada."}), 404
            if actor.get("role") != "Institucion" and owner_row[0] != doc:
                log_audit("ACCESO_DENEGADO", f"/api/evaluaciones/{cod_resena}", "DENEGADO", "Intento de editar reseña ajena", nivel="S")
                return jsonify({"statusCode": 403, "message": "Solo puedes editar tus propias evaluaciones."}), 403
            cur.execute(
                """
                UPDATE Evaluacion
                   SET calificacion = :calificacion,
                       indiceSeguridad = :indiceSeguridad,
                       comentario = :comentario
                 WHERE codResena = :codResena AND docIdentidad = :docIdentidad
                """,
                {
                    "codResena": cod_resena,
                    "docIdentidad": owner_row[0],
                    "calificacion": calif,
                    "indiceSeguridad": seg,
                    "comentario": (body.get("comentario") or "").strip() or None,
                },
            )
            if cur.rowcount == 0:
                raise InvalidPayload("Evaluación inexistente o no pertenece al visitante activo.")

    return jsonify({"message": "Evaluación actualizada correctamente."})


@bp.delete("/<int:cod_resena>")
def eliminar_evaluacion(cod_resena: int):
    actor = current_actor() or {}
    with db.transaction() as conn:
        with conn.cursor() as cur:
            cur.execute("SELECT docIdentidad FROM Evaluacion WHERE codResena = :cod", {"cod": cod_resena})
            owner_row = cur.fetchone()
            if not owner_row:
                return jsonify({"statusCode": 404, "message": "Evaluación no encontrada."}), 404
            if actor.get("role") != "Institucion" and owner_row[0] != actor.get("docIdentidadVis"):
                log_audit("ACCESO_DENEGADO", f"/api/evaluaciones/{cod_resena}", "DENEGADO", "Intento de eliminar reseña ajena", nivel="S")
                return jsonify({"statusCode": 403, "message": "No tienes permisos para eliminar esta evaluación."}), 403
            cur.execute("DELETE FROM Evaluacion WHERE codResena = :cod", {"cod": cod_resena})
    return jsonify({"message": "Evaluación eliminada correctamente."})
