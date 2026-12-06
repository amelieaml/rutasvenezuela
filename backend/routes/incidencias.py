from flask import Blueprint, jsonify, request
import oracledb
from backend.authz import current_actor
from backend.db import db
from backend.validation import parse_date, parse_int

bp = Blueprint("incidencias", __name__, url_prefix="/api/incidencias")


@bp.get("")
def listar():
    id_usuario = request.args.get("idUsuario")
    estado = request.args.get("estado")
    search = request.args.get("search")

    conds = []
    binds = {}
    if id_usuario:
        try:
            binds["idUsuario"] = int(id_usuario)
            conds.append("i.idUsuario = :idUsuario")
        except ValueError:
            pass
    if estado:
        conds.append("i.estadoOperativo = :estado")
        binds["estado"] = estado
    if search:
        conds.append(
            "(LOWER(i.descripcion) LIKE :q OR LOWER(NVL(i.nombreH, '')) LIKE :q OR LOWER(NVL(v.nombre, '')) LIKE :q OR TO_CHAR(i.numReporte) LIKE :q)"
        )
        binds["q"] = f"%{search.lower()}%"

    where = f"WHERE {' AND '.join(conds)}" if conds else ""
    rows = db.query(
        f"""
        SELECT i.numReporte AS "numReporte",
               i.descripcion AS "descripcion",
               TO_CHAR(i.fechaDeteccion, 'YYYY-MM-DD') AS "fechaDeteccion",
               i.horaDeteccion AS "horaDeteccion",
               TO_CHAR(i.fechaEstimadaResolucion, 'YYYY-MM-DD') AS "fechaEstimadaResolucion",
               i.nivelSeveridad AS "nivelSeveridad",
               i.estadoOperativo AS "estadoOperativo",
               TO_CHAR(i.fechaVerificacion, 'YYYY-MM-DD') AS "fechaVerificacion",
               i.rifIVerifica AS "rifIVerifica",
               TO_CHAR(i.fechaCierre, 'YYYY-MM-DD') AS "fechaCierre",
               i.rifICierra AS "rifICierra",
               TO_CHAR(i.fechaNuevaProrroga, 'YYYY-MM-DD') AS "fechaNuevaProrroga",
               i.justificacionProrroga AS "justificacionProrroga",
               i.idUsuario AS "idUsuario",
               i.idV AS "idV",
               v.nombre AS "nombreVia",
               i.nombreH AS "nombreH",
               i.nombreP AS "nombreP",
               i.nombreMH AS "nombreMH",
               i.nombreEH AS "nombreEH",
               CASE WHEN i.idV IS NOT NULL THEN 'Via' ELSE 'Hito' END AS "tipoAfectacion",
               CASE WHEN i.idV IS NOT NULL THEN v.nombre ELSE i.nombreH || ' (' || i.nombreP || ')' END AS "afectado",
               COALESCE(
                 vis.nombres || ' ' || vis.apellidos,
                 inst.denomOf,
                 'Guia ' || g.codLicencia,
                 'Usuario #' || i.idUsuario
               ) AS "reportadoPor"
        FROM Incidencia i
        LEFT JOIN Via v ON v.idV = i.idV
        LEFT JOIN Visitante vis ON vis.idUsuario = i.idUsuario
        LEFT JOIN Institucion inst ON inst.idUsuario = i.idUsuario
        LEFT JOIN Guia g ON g.idUsuario = i.idUsuario
        {where}
        ORDER BY i.numReporte DESC
        """,
        binds,
    )
    return jsonify(rows)


@bp.post("")
def reportar():
    actor = current_actor() or {}
    body = request.get_json(force=True) or {}
    es_via = body.get("tipoAfectacion") == "Via"
    uid = (
        int(actor["idUsuario"])
        if actor.get("role") != "Institucion" or not body.get("idUsuario")
        else parse_int(body.get("idUsuario"), "idUsuario", required=True)
    )

    with db.transaction() as conn:
        with conn.cursor() as cur:
            num_out = cur.var(oracledb.NUMBER)
            cur.execute(
                """
                BEGIN
                  sp_reportar_incidencia(
                    p_descripcion             => :descripcion,
                    p_fechaEstimadaResolucion => :fechaEstimadaResolucion,
                    p_nivelSeveridad          => :nivelSeveridad,
                    p_idUsuario               => :idUsuario,
                    p_idV                     => :idV,
                    p_nombreH                 => :nombreH,
                    p_nombreP                 => :nombreP,
                    p_nombreMH                => :nombreMH,
                    p_nombreEH                => :nombreEH,
                    p_numReporte_out          => :numReporteOut
                  );
                END;
                """,
                {
                    "descripcion": body.get("descripcion"),
                    "fechaEstimadaResolucion": parse_date(
                        body.get("fechaEstimadaResolucion"),
                        "fechaEstimadaResolucion",
                        required=True,
                    ),
                    "nivelSeveridad": body.get("nivelSeveridad") or "medio",
                    "idUsuario": uid,
                    "idV": parse_int(body.get("idV"), "idV", required=True) if es_via else None,
                    "nombreH": None if es_via else body.get("nombreH"),
                    "nombreP": None if es_via else body.get("nombreP"),
                    "nombreMH": None if es_via else body.get("nombreMH"),
                    "nombreEH": None if es_via else body.get("nombreEH"),
                    "numReporteOut": num_out,
                },
            )
            val = num_out.getvalue()
            return jsonify({"message": "Incidencia reportada correctamente.", "numReporte": int(val) if val is not None else None})


@bp.patch("/<int:num_reporte>/verificar")
def verificar(num_reporte: int):
    actor = current_actor() or {}
    body = request.get_json(force=True) or {}
    rif_ver = actor.get("rifI") or body.get("rifIVerifica")
    db.execute(
        """
        BEGIN
          sp_verificar_incidencia(
            p_numReporte     => :numReporte,
            p_rifIVerifica   => :rifIVerifica,
            p_nivelSeveridad => :nivelSeveridad
          );
        END;
        """,
        {
            "numReporte": num_reporte,
            "rifIVerifica": rif_ver,
            "nivelSeveridad": body.get("nivelSeveridad"),
        },
    )
    return jsonify({"message": "Incidencia verificada y activada."})


@bp.patch("/<int:num_reporte>/prorrogar")
def prorrogar(num_reporte: int):
    body = request.get_json(force=True) or {}
    db.execute(
        """
        BEGIN
          sp_prorrogar_incidencia(
            p_numReporte            => :numReporte,
            p_fechaNuevaProrroga    => :fechaNuevaProrroga,
            p_justificacionProrroga => :justificacionProrroga
          );
        END;
        """,
        {
            "numReporte": num_reporte,
            "fechaNuevaProrroga": parse_date(
                body.get("fechaNuevaProrroga"), "fechaNuevaProrroga", required=True
            ),
            "justificacionProrroga": body.get("justificacionProrroga"),
        },
    )
    return jsonify({"message": "Prorroga registrada correctamente."})


@bp.patch("/<int:num_reporte>/cerrar")
def cerrar(num_reporte: int):
    actor = current_actor() or {}
    body = request.get_json(force=True) or {}
    rif_cie = actor.get("rifI") or body.get("rifICierra")
    db.execute(
        """
        BEGIN
          sp_cerrar_incidencia(
            p_numReporte => :numReporte,
            p_rifICierra => :rifICierra
          );
        END;
        """,
        {"numReporte": num_reporte, "rifICierra": rif_cie},
    )
    return jsonify({"message": "Incidencia cerrada como resuelta."})
