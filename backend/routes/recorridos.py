from flask import Blueprint, jsonify, request
import oracledb
from backend.authz import current_actor, log_audit
from backend.db import db

bp = Blueprint("recorridos", __name__, url_prefix="/api/recorridos")


@bp.get("")
def listar():
    actor = current_actor() or {}
    role = actor.get("role")
    doc = request.args.get("docIdentidadVis")
    if role == "Visitante":
        doc = actor.get("docIdentidadVis")
    elif role != "Institucion" and not doc:
        return jsonify({"recorridos": [], "detalleActivo": None})
    where = "WHERE rec.docIdentidadVis = :docIdentidadVis" if doc else ""
    binds = {"docIdentidadVis": doc} if doc else {}

    recorridos = db.query(
        f"""
        SELECT rec.idR AS "idR",
               TO_CHAR(rec.fechaInicio, 'YYYY-MM-DD') AS "fechaInicio",
               TO_CHAR(rec.fechaFin, 'YYYY-MM-DD') AS "fechaFin",
               rec.completado AS "completado",
               rec.nombreR AS "nombreR",
               rec.nombreM AS "nombreM",
               rec.nombreE AS "nombreE",
               rec.docIdentidadVis AS "docIdentidadVis",
               r.duracion AS "duracion",
               r.nivelDificultad AS "nivelDificultad",
               fn_ruta_operativa(rec.nombreR, rec.nombreM, rec.nombreE) AS "rutaOperativa",
               fn_contar_incidencias_ruta(rec.nombreR, rec.nombreM, rec.nombreE) AS "incidenciasRuta"
        FROM Recorrido rec
        JOIN Ruta r ON r.nombreR = rec.nombreR AND r.nombreM = rec.nombreM AND r.nombreE = rec.nombreE
        {where}
        ORDER BY rec.completado ASC, rec.idR DESC
        """,
        binds,
    )

    activo = next((r for r in recorridos if r["completado"] == "N"), None)
    detalle_activo = None

    if activo:
        key = {"nombreR": activo["nombreR"], "nombreM": activo["nombreM"], "nombreE": activo["nombreE"]}
        hitos = db.query(
            """
            SELECT scp.orden AS "orden",
                   scp.nombreH AS "nombreH",
                   scp.nombreP AS "nombreP",
                   scp.nombreMH AS "nombreMH",
                   scp.nombreEH AS "nombreEH",
                   h.estadoOperativo AS "estadoOperativo",
                   CASE WHEN EXISTS (
                     SELECT 1 FROM pasaPor pp
                     WHERE pp.docIdentidad = :docIdentidadVis
                       AND pp.nombreH = scp.nombreH AND pp.nombreP = scp.nombreP
                       AND pp.nombreMH = scp.nombreMH AND pp.nombreEH = scp.nombreEH
                   ) THEN 'S' ELSE 'N' END AS "visitado"
            FROM SeConformaPor scp
            JOIN Hito h ON h.nombreH = scp.nombreH AND h.nombreP = scp.nombreP AND h.nombreM = scp.nombreMH AND h.nombreE = scp.nombreEH
            WHERE scp.nombreR = :nombreR AND scp.nombreM = :nombreM AND scp.nombreE = :nombreE
            ORDER BY scp.orden
            """,
            {**key, "docIdentidadVis": activo["docIdentidadVis"]},
        )
        alertas = db.query(
            """
            SELECT i.numReporte AS "numReporte",
                   i.descripcion AS "descripcion",
                   i.nivelSeveridad AS "nivelSeveridad",
                   TO_CHAR(i.fechaEstimadaResolucion, 'YYYY-MM-DD') AS "fechaEstimadaResolucion",
                   CASE WHEN i.idV IS NOT NULL THEN 'Via: ' || (SELECT v.nombre FROM Via v WHERE v.idV = i.idV)
                        ELSE 'Hito: ' || i.nombreH END AS "afectado"
            FROM Incidencia i
            WHERE i.estadoOperativo = 'activo'
              AND (
                i.idV IN (SELECT s.idV FROM SeDesplegaEn s WHERE s.nombreR = :nombreR AND s.nombreM = :nombreM AND s.nombreE = :nombreE)
                OR EXISTS (
                  SELECT 1 FROM SeConformaPor scp
                  WHERE scp.nombreR = :nombreR AND scp.nombreM = :nombreM AND scp.nombreE = :nombreE
                    AND scp.nombreH = i.nombreH AND scp.nombreP = i.nombreP AND scp.nombreMH = i.nombreMH AND scp.nombreEH = i.nombreEH
                )
              )
            """,
            key,
        )
        alternativas = db.query(
            """
            SELECT r.nombreR AS "nombreR",
                   r.nombreM AS "nombreM",
                   r.nombreE AS "nombreE",
                   r.duracion AS "duracion",
                   r.nivelDificultad AS "nivelDificultad"
            FROM Ruta r
            WHERE r.nombreR <> :nombreR
              AND fn_ruta_operativa(r.nombreR, r.nombreM, r.nombreE) = 'S'
            ORDER BY r.duracion
            """,
            {"nombreR": activo["nombreR"]},
        )
        detalle_activo = {"recorrido": activo, "hitos": hitos, "alertas": alertas, "alternativas": alternativas}

    return jsonify({"recorridos": recorridos, "detalleActivo": detalle_activo})


@bp.post("/iniciar")
def iniciar():
    actor = current_actor() or {}
    body = request.get_json(force=True) or {}
    doc = (
        actor.get("docIdentidadVis")
        if actor.get("role") == "Visitante"
        else body.get("docIdentidadVis")
    )
    with db.transaction() as conn:
        with conn.cursor() as cur:
            id_out = cur.var(oracledb.NUMBER)
            cur.execute(
                """
                BEGIN
                  sp_iniciar_recorrido(
                    p_nombreR         => :nombreR,
                    p_nombreM         => :nombreM,
                    p_nombreE         => :nombreE,
                    p_docIdentidadVis => :docIdentidadVis,
                    p_idR_out         => :idROut
                  );
                END;
                """,
                {
                    "nombreR": body.get("nombreR"),
                    "nombreM": body.get("nombreM"),
                    "nombreE": body.get("nombreE"),
                    "docIdentidadVis": doc,
                    "idROut": id_out,
                },
            )
            val = id_out.getvalue()
            return jsonify({"message": "Recorrido iniciado. Buen viaje.", "idR": int(val) if val is not None else None})


@bp.post("/paso")
def registrar_paso_hito():
    actor = current_actor() or {}
    body = request.get_json(force=True) or {}
    doc = (
        actor.get("docIdentidadVis")
        if actor.get("role") == "Visitante"
        else (body.get("docIdentidad") or body.get("docIdentidadVis") or "").strip()
    )
    nombre_h = (body.get("nombreH") or "").strip()
    nombre_p = (body.get("nombreP") or "").strip()
    nombre_mh = (body.get("nombreMH") or body.get("nombreM") or "").strip()
    nombre_eh = (body.get("nombreEH") or body.get("nombreE") or "").strip()
    if not (doc and nombre_h and nombre_p and nombre_mh and nombre_eh):
        return jsonify({"statusCode": 400, "message": "Faltan datos del visitante o del hito."}), 400

    db.execute(
        """
        BEGIN
          INSERT INTO pasaPor (docIdentidad, nombreH, nombreP, nombreMH, nombreEH)
          VALUES (:docIdentidad, :nombreH, :nombreP, :nombreMH, :nombreEH);
        EXCEPTION
          WHEN DUP_VAL_ON_INDEX THEN NULL;
        END;
        """,
        {
            "docIdentidad": doc,
            "nombreH": nombre_h,
            "nombreP": nombre_p,
            "nombreMH": nombre_mh,
            "nombreEH": nombre_eh,
        },
    )
    return jsonify({"message": f"Paso por {nombre_h} registrado en tu historial."})


@bp.patch("/<int:id_r>/completar")
def completar(id_r: int):
    actor = current_actor() or {}
    if actor.get("role") != "Institucion":
        rows = db.query('SELECT docIdentidadVis AS "doc" FROM Recorrido WHERE idR = :idR', {"idR": id_r})
        if not rows:
            return jsonify({"statusCode": 404, "message": "Recorrido no encontrado."}), 404
        if rows[0]["doc"] != actor.get("docIdentidadVis"):
            log_audit("ACCESO_DENEGADO", f"/api/recorridos/{id_r}/completar", "DENEGADO", "Intento de completar recorrido ajeno", nivel="S")
            return jsonify({"statusCode": 403, "message": "Solo puedes completar tus propios recorridos."}), 403
    db.execute("BEGIN sp_completar_recorrido(:idR); END;", {"idR": id_r})
    return jsonify({"message": "Recorrido completado exitosamente."})
