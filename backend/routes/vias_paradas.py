from flask import Blueprint, jsonify, request
import oracledb
from backend.db import db

bp = Blueprint("vias_paradas", __name__, url_prefix="/api")


# ======================== VIAS ========================

@bp.get("/vias")
def listar_vias():
    search = request.args.get("search")
    estado = request.args.get("estado")

    conds = []
    binds = {}
    if search:
        conds.append("(LOWER(v.nombre) LIKE :q OR LOWER(v.tipo) LIKE :q OR LOWER(v.condicionTerreno) LIKE :q)")
        binds["q"] = f"%{search.lower()}%"
    if estado:
        conds.append("v.estadoOperativo = :estado")
        binds["estado"] = estado

    where = f"WHERE {' AND '.join(conds)}" if conds else ""
    rows = db.query(
        f"""
        SELECT v.idV AS "idV",
               v.nombre AS "nombre",
               v.tipo AS "tipo",
               v.estadoOperativo AS "estadoOperativo",
               v.condicionTerreno AS "condicionTerreno",
               v.longitud AS "longitud",
               v.latitud AS "latitud",
               v.elevacion AS "elevacion",
               (SELECT LISTAGG(m.valor, ', ') WITHIN GROUP (ORDER BY m.valor)
                FROM Modos m WHERE m.idV = v.idV) AS "modos"
        FROM Via v
        {where}
        ORDER BY v.idV
        """,
        binds,
    )
    return jsonify(rows)


@bp.post("/vias")
def registrar_via():
    body = request.get_json(force=True) or {}
    elev = body.get("elevacion")
    elev_val = float(elev) if elev not in (None, "") else None

    with db.transaction() as conn:
        with conn.cursor() as cur:
            id_out = cur.var(oracledb.NUMBER)
            cur.execute(
                """
                BEGIN
                  sp_registrar_via(
                    p_nombre           => :nombre,
                    p_tipo             => :tipo,
                    p_condicionTerreno => :condicionTerreno,
                    p_longitud         => :longitud,
                    p_latitud          => :latitud,
                    p_elevacion        => :elevacion,
                    p_modo_inicial     => :modoInicial,
                    p_idV_out          => :idVOut
                  );
                END;
                """,
                {
                    "nombre": body.get("nombre"),
                    "tipo": body.get("tipo"),
                    "condicionTerreno": body.get("condicionTerreno"),
                    "longitud": float(body.get("longitud")),
                    "latitud": float(body.get("latitud")),
                    "elevacion": elev_val,
                    "modoInicial": body.get("modoInicial") or None,
                    "idVOut": id_out,
                },
            )
            val = id_out.getvalue()
            return jsonify({"message": "Via registrada correctamente.", "idV": int(val) if val is not None else None})


@bp.patch("/vias/<int:id_v>")
def actualizar_via(id_v: int):
    body = request.get_json(force=True) or {}
    db.execute(
        """
        BEGIN
          sp_actualizar_via(
            p_idV              => :idV,
            p_estadoOperativo  => :estadoOperativo,
            p_condicionTerreno => :condicionTerreno
          );
        END;
        """,
        {
            "idV": id_v,
            "estadoOperativo": body.get("estadoOperativo"),
            "condicionTerreno": body.get("condicionTerreno"),
        },
    )
    return jsonify({"message": "Via actualizada correctamente."})


@bp.delete("/vias/<int:id_v>")
def eliminar_via(id_v: int):
    db.execute("BEGIN sp_eliminar_via(:idV); END;", {"idV": id_v})
    return jsonify({"message": "Via eliminada correctamente."})


# ======================== PARADAS ========================

@bp.get("/paradas")
def listar_paradas():
    search = request.args.get("search")
    estado = request.args.get("estado")

    conds = []
    binds = {}
    if search:
        conds.append("(LOWER(p.codPT) LIKE :q OR LOWER(p.nombrePT) LIKE :q OR LOWER(p.modalidad) LIKE :q)")
        binds["q"] = f"%{search.lower()}%"
    if estado:
        conds.append("p.estadoOperativo = :estado")
        binds["estado"] = estado

    where = f"WHERE {' AND '.join(conds)}" if conds else ""
    rows = db.query(
        f"""
        SELECT p.codPT AS "codPT",
               p.nombrePT AS "nombrePT",
               p.modalidad AS "modalidad",
               p.tarifaBasica AS "tarifaBasica",
               p.nivelDiscapacidad AS "nivelDiscapacidad",
               p.longitud AS "longitud",
               p.latitud AS "latitud",
               p.elevacion AS "elevacion",
               p.estadoOperativo AS "estadoOperativo",
               p.frecuencia AS "frecuencia",
               p.capacidadAforo AS "capacidadAforo",
               p.apertura AS "apertura",
               p.cierre AS "cierre",
               fn_tiempo_llegada_parada(p.codPT, 1) AS "tiempoEstimadoMin",
               (SELECT LISTAGG(e.valor, ', ') WITHIN GROUP (ORDER BY e.valor)
                FROM Equipamiento e WHERE e.codPT = p.codPT) AS "equipamiento",
               (SELECT LISTAGG(v.nombre, ', ') WITHIN GROUP (ORDER BY v.nombre)
                FROM LocalizadaEn l JOIN Via v ON v.idV = l.idV
                WHERE l.codPT = p.codPT) AS "vias"
        FROM ParadaTransporte p
        {where}
        ORDER BY p.codPT
        """,
        binds,
    )
    return jsonify(rows)


@bp.post("/paradas")
def registrar_parada():
    body = request.get_json(force=True) or {}
    elev = body.get("elevacion")
    elev_val = float(elev) if elev not in (None, "") else None

    db.execute(
        """
        BEGIN
          sp_registrar_parada(
            p_codPT             => :codPT,
            p_nombrePT          => :nombrePT,
            p_modalidad         => :modalidad,
            p_tarifaBasica      => :tarifaBasica,
            p_nivelDiscapacidad => :nivelDiscapacidad,
            p_longitud          => :longitud,
            p_latitud           => :latitud,
            p_elevacion         => :elevacion,
            p_frecuencia        => :frecuencia,
            p_capacidadAforo    => :capacidadAforo,
            p_apertura          => :apertura,
            p_cierre            => :cierre,
            p_idV               => :idV,
            p_equipamiento      => :equipamiento
          );
        END;
        """,
        {
            "codPT": body.get("codPT"),
            "nombrePT": body.get("nombrePT"),
            "modalidad": body.get("modalidad"),
            "tarifaBasica": float(body.get("tarifaBasica")),
            "nivelDiscapacidad": body.get("nivelDiscapacidad"),
            "longitud": float(body.get("longitud")),
            "latitud": float(body.get("latitud")),
            "elevacion": elev_val,
            "frecuencia": int(body.get("frecuencia")),
            "capacidadAforo": int(body.get("capacidadAforo")),
            "apertura": body.get("apertura"),
            "cierre": body.get("cierre"),
            "idV": int(body.get("idV")),
            "equipamiento": body.get("equipamiento") or None,
        },
    )
    return jsonify({"message": "Parada registrada correctamente."})


@bp.patch("/paradas/<cod_pt>")
def actualizar_parada(cod_pt: str):
    body = request.get_json(force=True) or {}
    db.execute(
        """
        BEGIN
          sp_actualizar_parada(
            p_codPT           => :codPT,
            p_estadoOperativo => :estadoOperativo,
            p_tarifaBasica    => :tarifaBasica,
            p_frecuencia      => :frecuencia,
            p_apertura        => :apertura,
            p_cierre          => :cierre
          );
        END;
        """,
        {
            "codPT": cod_pt,
            "estadoOperativo": body.get("estadoOperativo"),
            "tarifaBasica": float(body.get("tarifaBasica")),
            "frecuencia": int(body.get("frecuencia")),
            "apertura": body.get("apertura"),
            "cierre": body.get("cierre"),
        },
    )
    return jsonify({"message": "Parada actualizada correctamente."})


@bp.delete("/paradas/<cod_pt>")
def eliminar_parada(cod_pt: str):
    db.execute("BEGIN sp_eliminar_parada(:codPT); END;", {"codPT": cod_pt})
    return jsonify({"message": "Parada eliminada correctamente."})
