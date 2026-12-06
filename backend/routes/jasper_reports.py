import json
import os
import re
import shutil
import subprocess
import tempfile
from pathlib import Path
from flask import Blueprint, Response, jsonify, request
from backend.db import db
from backend.validation import parse_date

bp = Blueprint("jasper_reports", __name__, url_prefix="/api/jasper")
reportes_bp = Blueprint("reportes", __name__, url_prefix="/api/reportes")

BASE_DIR = Path(__file__).resolve().parents[2]
REPORTS_DIR = BASE_DIR / "reports"
JRXML_DIR = REPORTS_DIR / "jrxml"
JASPER_DIR = REPORTS_DIR / "jasper"
RUNNER_CLASSES = REPORTS_DIR / "runner" / "classes"
LIB_DIR = REPORTS_DIR / "lib"

ORACLE_JDK_JAVA = Path(r"C:\app\moren_y5x08d4\product\21c\dbhomeXE\jdk\bin\java.exe")

REPORT_MAP = {
    "rp01": "RP-01",
    "rp02": "RP-02",
    "rp03": "RP-03",
    "rp04": "RP-04",
    "rp05": "RP-05",
    "rp06": "RP-06",
    "rp07": "RP-07",
    "rp08": "RP-08",
    "rp09": "RP-09",
    "rp10": "RP-10",
}


def _find_java_exe() -> str | None:
    if ORACLE_JDK_JAVA.exists():
        return str(ORACLE_JDK_JAVA)
    return shutil.which("java")


def _build_jdbc_url(dsn: str) -> str:
    clean = (dsn or "localhost:1521/XEPDB1").strip()
    if clean.startswith("("):
        return f"jdbc:oracle:thin:@{clean}"
    return f"jdbc:oracle:thin:@//{clean}"


def _build_params(rp_key: str) -> list[str]:
    q = request.args
    mapping: dict[str, str | None] = {}
    if rp_key == "rp01":
        mapping = {"P_ESTADO": q.get("estado"), "P_MES": q.get("mes")}
    elif rp_key == "rp02":
        mapping = {"P_ESTADO_OP": q.get("estadoOperativo"), "P_MUNICIPIO": q.get("municipio")}
    elif rp_key == "rp03":
        mapping = {"P_ESTADO": q.get("estado"), "P_CATEGORIA": q.get("categoria")}
    elif rp_key == "rp04":
        mapping = {
            "P_SEVERIDAD": q.get("severidad"),
            "P_ZONA": q.get("zona"),
            "P_FECHA_DESDE": q.get("fechaDesde"),
            "P_FECHA_HASTA": q.get("fechaHasta"),
        }
    elif rp_key == "rp05":
        mapping = {
            "P_CATEGORIA": q.get("categoria"),
            "P_ESTADO": q.get("estado") or q.get("region"),
        }
    elif rp_key == "rp06":
        mapping = {"P_MUNICIPIO": q.get("municipio"), "P_MODALIDAD": q.get("modalidad")}
    elif rp_key == "rp07":
        mapping = {"P_TIPO": q.get("tipo"), "P_MES": q.get("mes")}
    elif rp_key == "rp08":
        mapping = {"P_ESTADO": q.get("estado"), "P_MES": q.get("mes")}
    elif rp_key == "rp09":
        mapping = {"P_ESPECIALIDAD": q.get("especialidad")}
    elif rp_key == "rp10":
        mapping = {"P_RUTA": q.get("ruta"), "P_HITO": q.get("hito")}

    args = []
    for k, v in mapping.items():
        val = (v or "").strip()
        if val:
            args.append(f"{k}={val}")
    return args


def _beautify_jasper_html(raw_html: str) -> str:
    inject_css = """
    <style>
      body { margin: 0; padding: 8px; background: #ffffff; font-family: Arial, sans-serif; }
      table.jrPage { width: 100% !important; max-width: 100%; margin: 0 auto !important; border-collapse: collapse; }
      img { max-width: 100%; height: auto !important; }
    </style>
    """
    if "</head>" in raw_html:
        return raw_html.replace("</head>", inject_css + "</head>", 1)
    return inject_css + raw_html


def _run_jasper(mode: str, rp_key: str, out_file: Path, extra_args: list[str] | None = None):
    java_exe = _find_java_exe()
    if not java_exe:
        return None, (jsonify({"statusCode": 500, "message": "Java JDK no disponible para ejecutar reportes."}), 500)

    report_name = REPORT_MAP[rp_key]
    jasper_path = JASPER_DIR / f"{report_name}.jasper"
    if not jasper_path.exists():
        return None, (jsonify({"statusCode": 500, "message": f"Plantilla compilada {report_name}.jasper no encontrada."}), 500)

    cfg = db._load_config()
    if not cfg.get("user") or not cfg.get("password"):
        return None, (jsonify({"statusCode": 503, "message": "Configura DB_USER y DB_PASSWORD en .env."}), 503)

    jdbc_url = _build_jdbc_url(cfg.get("dsn", "localhost:1521/XEPDB1"))
    cp = f"{RUNNER_CLASSES}{os.pathsep}{LIB_DIR}/*"
    param_args = _build_params(rp_key)
    cmd = [
        java_exe,
        "-Djava.awt.headless=true",
        "-cp",
        cp,
        "JasperRunner",
        mode,
        str(jasper_path),
        *(extra_args or []),
        str(out_file),
        jdbc_url,
        cfg["user"],
        cfg["password"],
        *param_args,
    ]
    proc = subprocess.run(cmd, capture_output=True, text=True, timeout=45)
    if proc.returncode != 0 or not out_file.exists():
        err_msg = (proc.stderr or proc.stdout or "Error al generar reporte.").strip()
        err_msg = re.sub(r"password=[^\s]+", "password=***", err_msg, flags=re.IGNORECASE)
        return None, (jsonify({"statusCode": 500, "message": f"Error en reporte: {err_msg}"}), 500)
    return out_file, None


def _transform_jasper_rows(rp_key: str, raw_rows: list[dict]):
    if rp_key == "rp01":
        return [
            {
                "estado": r.get("ESTADO"),
                "municipio": r.get("MUNICIPIO"),
                "hito": r.get("HITO"),
                "mes": r.get("MES"),
                "totalVisitas": r.get("TOTAL_VISITAS") or 0,
                "visitantesUnicos": r.get("VISITANTES_UNICOS") or 0,
            }
            for r in raw_rows
        ]
    if rp_key == "rp02":
        return [
            {
                "hito": r.get("HITO"),
                "municipio": r.get("MUNICIPIO"),
                "estadoOperativo": r.get("ESTADO_OPERATIVO"),
                "totalIncidencias": r.get("TOTAL_INCIDENCIAS") or 0,
                "incidenciasActivas": r.get("INCIDENCIAS_ACTIVAS") or 0,
                "diasSinServicio": r.get("DIAS_SIN_SERVICIO") or 0,
            }
            for r in raw_rows
        ]
    if rp_key == "rp03":
        return [
            {
                "hito": r.get("HITO"),
                "municipio": r.get("MUNICIPIO"),
                "estado": r.get("ESTADO"),
                "parroquia": r.get("PARROQUIA"),
                "estadoOperativo": r.get("ESTADO_OPERATIVO"),
                "categorias": r.get("CATEGORIAS"),
            }
            for r in raw_rows
        ]
    if rp_key == "rp04":
        return [
            {
                "severidad": r.get("SEVERIDAD"),
                "zona": r.get("ZONA"),
                "totalIncidencias": r.get("TOTAL_INCIDENCIAS") or 0,
                "activas": r.get("ACTIVAS") or 0,
                "resueltas": r.get("RESUELTAS") or 0,
                "promedioDiasResolucion": r.get("PROMEDIO_DIAS"),
            }
            for r in raw_rows
        ]
    if rp_key == "rp05":
        return [
            {
                "nombreR": r.get("NOMBRE_RUTA"),
                "estado": r.get("REGION"),
                "municipio": r.get("MUNICIPIO"),
                "totalRecorridos": r.get("TOTAL_RECORRIDOS") or 0,
                "calificacionPromedio": r.get("VALORACION_PROM"),
            }
            for r in raw_rows
        ]
    if rp_key == "rp06":
        return [
            {
                "codPT": r.get("COD_PT"),
                "nombrePT": r.get("PARADA"),
                "municipio": r.get("MUNICIPIO"),
                "modalidad": r.get("MODALIDAD"),
                "estadoOperativo": r.get("ESTADO_OPERATIVO"),
                "nivelDiscapacidad": r.get("ACCESIBILIDAD"),
                "capacidadAforo": r.get("AFORO") or 0,
                "totalEquipamiento": r.get("TOTAL_EQUIPAMIENTO") or 0,
            }
            for r in raw_rows
        ]
    if rp_key == "rp07":
        return [
            {
                "nombre": r.get("NOMBRE"),
                "tipo": r.get("TIPO"),
                "ingresoEstimado": r.get("INGRESOS") or 0,
                "ocupacionPct": r.get("OCUPACION_PCT") or 0,
                "experienciasActivas": r.get("EXPERIENCIAS_ACTIVAS") or 0,
            }
            for r in raw_rows
        ]
    if rp_key == "rp08":
        por_mes = [
            {
                "mes": r.get("MES"),
                "emitidas": int(r.get("EMITIDAS") or 0),
                "canjeadas": int(r.get("CANJEADAS") or 0),
                "canceladas": int(r.get("CANCELADAS") or 0),
                "vencidas": int(r.get("VENCIDAS") or 0),
                "total": int(r.get("TOTAL") or 0),
            }
            for r in raw_rows
        ]
        resumen = [
            {"estado": "emitido", "cantidad": sum(x["emitidas"] for x in por_mes)},
            {"estado": "canjeado", "cantidad": sum(x["canjeadas"] for x in por_mes)},
            {"estado": "cancelado", "cantidad": sum(x["canceladas"] for x in por_mes)},
            {"estado": "vencido", "cantidad": sum(x["vencidas"] for x in por_mes)},
        ]
        return {"porMes": por_mes, "resumen": resumen}
    if rp_key == "rp09":
        return [
            {
                "codLicencia": r.get("GUIA"),
                "zona": r.get("ZONA"),
                "especialidades": r.get("ESPECIALIDAD"),
                "calificacionPromedio": r.get("EVALUACION_PROM"),
                "horasServicio": r.get("HORAS_SERVICIO") or 0,
            }
            for r in raw_rows
        ]
    if rp_key == "rp10":
        return [
            {
                "tipo": r.get("TIPO"),
                "nombre": r.get("NOMBRE"),
                "estado": r.get("ESTADO"),
                "totalEvaluaciones": r.get("TOTAL_EVALUACIONES") or 0,
                "satisfaccionPromedio": r.get("SATISFACCION_PROM") or 0,
                "seguridadPromedio": r.get("SEGURIDAD_PROM") or 0,
            }
            for r in raw_rows
        ]
    return raw_rows


@bp.get("/status")
def jasper_status():
    java_exe = _find_java_exe()
    jasper_files = sorted(p.name for p in JASPER_DIR.glob("*.jasper")) if JASPER_DIR.exists() else []
    jrxml_files = sorted(p.name for p in JRXML_DIR.glob("*.jrxml")) if JRXML_DIR.exists() else []
    return jsonify(
        {
            "ready": bool(java_exe and RUNNER_CLASSES.exists() and len(jasper_files) == 10),
            "java": java_exe,
            "jrxmlCount": len(jrxml_files),
            "jasperCount": len(jasper_files),
            "jasperFiles": jasper_files,
        }
    )


@bp.get("/<rp_id>")
def render_jasper_report(rp_id: str):
    rp_key = (rp_id or "").strip().lower()
    if rp_key not in REPORT_MAP:
        return jsonify({"statusCode": 404, "message": f"Reporte '{rp_id}' no existe."}), 404

    fmt = (request.args.get("format") or "pdf").strip().lower()
    if fmt not in ("html", "pdf"):
        return jsonify({"statusCode": 400, "message": "Formato permitido: html o pdf."}), 400

    report_name = REPORT_MAP[rp_key]
    with tempfile.TemporaryDirectory() as tmp_dir:
        out_file = Path(tmp_dir) / f"{report_name}.{fmt}"
        res_file, err_resp = _run_jasper("render", rp_key, out_file, extra_args=[fmt])
        if err_resp:
            return err_resp

        if fmt == "pdf":
            pdf_bytes = res_file.read_bytes()
            disposition = "inline" if request.args.get("inline") == "1" else "attachment"
            return Response(
                pdf_bytes,
                mimetype="application/pdf",
                headers={"Content-Disposition": f'{disposition}; filename="{report_name}_RutasVenezuela.pdf"'},
            )

        html_text = _beautify_jasper_html(res_file.read_text(encoding="utf-8", errors="replace"))
        return Response(html_text, mimetype="text/html; charset=utf-8")


@reportes_bp.get("/<rp_id>")
def data_from_jasper_report(rp_id: str):
    rp_key = (rp_id or "").strip().lower()
    if rp_key not in REPORT_MAP:
        return jsonify({"statusCode": 404, "message": f"Reporte '{rp_id}' no existe."}), 404

    report_name = REPORT_MAP[rp_key]
    with tempfile.TemporaryDirectory() as tmp_dir:
        out_file = Path(tmp_dir) / f"{report_name}.json"
        res_file, err_resp = _run_jasper("data", rp_key, out_file)
        if err_resp:
            return err_resp
        raw_rows = json.loads(res_file.read_text(encoding="utf-8"))
        return jsonify(_transform_jasper_rows(rp_key, raw_rows))


@reportes_bp.get("/mapa-afluencia")
def get_mapa_afluencia():
    estado = (request.args.get("estado") or "").strip()
    fecha_desde = request.args.get("fechaDesde")
    fecha_hasta = request.args.get("fechaHasta")

    conds = []
    binds = {}
    if estado:
        conds.append("f.nombreE = :estado")
        binds["estado"] = estado
    where = f"WHERE {' AND '.join(conds)}" if conds else ""

    visit_conds = []
    if fecha_desde:
        visit_conds.append("TRUNC(r.fechaInicio) >= :fechaDesde")
        binds["fechaDesde"] = parse_date(fecha_desde, "fechaDesde")
    if fecha_hasta:
        visit_conds.append("TRUNC(r.fechaInicio) <= :fechaHasta")
        binds["fechaHasta"] = parse_date(fecha_hasta, "fechaHasta")
    visit_where = f"WHERE {' AND '.join(visit_conds)}" if visit_conds else ""

    rows = db.query(
        f"""
        SELECT f.nombreH AS "nombreH",
               f.nombreP AS "nombreP",
               f.nombreM AS "nombreM",
               f.nombreE AS "nombreE",
               f.estadoOperativo AS "estadoOperativo",
               f.latitud AS "latitud",
               f.longitud AS "longitud",
               f.elevacion AS "elevacion",
               f.categorias AS "categorias",
               COALESCE(a.total_visitas, 0) AS "totalVisitas",
               COALESCE(c.incidencias_activas, 0) AS "incidenciasActivas"
        FROM (
            SELECT h.nombreH, h.nombreP, h.nombreM, h.nombreE, h.estadoOperativo,
                   h.latitud, h.longitud, h.elevacion,
                   LISTAGG(DISTINCT p.nombreC, ', ') WITHIN GROUP (ORDER BY p.nombreC) AS categorias
            FROM Hito h
            LEFT JOIN Pertenece p
              ON p.nombreH = h.nombreH AND p.nombreP = h.nombreP
             AND p.nombreM = h.nombreM AND p.nombreE = h.nombreE
            GROUP BY h.nombreH, h.nombreP, h.nombreM, h.nombreE, h.estadoOperativo,
                     h.latitud, h.longitud, h.elevacion
        ) f
        LEFT JOIN (
            SELECT sc.nombreH, sc.nombreP, sc.nombreMH AS nombreM, sc.nombreEH AS nombreE,
                   COUNT(r.idR) AS total_visitas
            FROM SeConformaPor sc
            JOIN Recorrido r
              ON r.nombreR = sc.nombreR AND r.nombreM = sc.nombreM AND r.nombreE = sc.nombreE
            {visit_where}
            GROUP BY sc.nombreH, sc.nombreP, sc.nombreMH, sc.nombreEH
        ) a
          ON a.nombreH = f.nombreH AND a.nombreP = f.nombreP
         AND a.nombreM = f.nombreM AND a.nombreE = f.nombreE
        LEFT JOIN (
            SELECT nombreH, nombreP, nombreMH, nombreEH,
                   SUM(CASE WHEN estadoOperativo = 'activo' THEN 1 ELSE 0 END) AS incidencias_activas
            FROM Incidencia
            GROUP BY nombreH, nombreP, nombreMH, nombreEH
        ) c
          ON c.nombreH = f.nombreH AND c.nombreP = f.nombreP
         AND c.nombreMH = f.nombreM AND c.nombreEH = f.nombreE
        {where}
        ORDER BY "totalVisitas" DESC, f.nombreH ASC
        """,
        binds,
    )
    return jsonify(rows)
