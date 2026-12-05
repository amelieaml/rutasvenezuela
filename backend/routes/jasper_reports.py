import os
import re
import shutil
import subprocess
import tempfile
from pathlib import Path
from flask import Blueprint, Response, jsonify, request
from backend.db import db

bp = Blueprint("jasper_reports", __name__, url_prefix="/api/jasper")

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

    fmt = (request.args.get("format") or "html").strip().lower()
    if fmt not in ("html", "pdf"):
        return jsonify({"statusCode": 400, "message": "Formato permitido: html o pdf."}), 400

    java_exe = _find_java_exe()
    if not java_exe:
        return jsonify({"statusCode": 500, "message": "Java JDK no disponible para ejecutar JasperReports."}), 500

    report_name = REPORT_MAP[rp_key]
    jasper_path = JASPER_DIR / f"{report_name}.jasper"
    if not jasper_path.exists():
        return jsonify({"statusCode": 500, "message": f"Plantilla compilada {report_name}.jasper no encontrada."}), 500

    cfg = db._load_config()
    if not cfg.get("user") or not cfg.get("password"):
        return jsonify({"statusCode": 503, "message": "Configura DB_USER y DB_PASSWORD en .env."}), 503

    jdbc_url = _build_jdbc_url(cfg.get("dsn", "localhost:1521/XEPDB1"))
    cp = f"{RUNNER_CLASSES}{os.pathsep}{LIB_DIR}/*"
    param_args = _build_params(rp_key)

    with tempfile.TemporaryDirectory() as tmp_dir:
        out_file = Path(tmp_dir) / f"{report_name}.{fmt}"
        cmd = [
            java_exe,
            "-Djava.awt.headless=true",
            "-cp",
            cp,
            "JasperRunner",
            "render",
            str(jasper_path),
            fmt,
            str(out_file),
            jdbc_url,
            cfg["user"],
            cfg["password"],
            *param_args,
        ]
        proc = subprocess.run(cmd, capture_output=True, text=True, timeout=45)
        if proc.returncode != 0 or not out_file.exists():
            err_msg = (proc.stderr or proc.stdout or "Error al generar reporte JasperReports.").strip()
            # Ocultar posibles credenciales en logs
            err_msg = re.sub(r"password=[^\s]+", "password=***", err_msg, flags=re.IGNORECASE)
            return jsonify({"statusCode": 500, "message": f"Error JasperReports: {err_msg}"}), 500

        if fmt == "pdf":
            pdf_bytes = out_file.read_bytes()
            disposition = "inline" if request.args.get("inline") == "1" else "attachment"
            return Response(
                pdf_bytes,
                mimetype="application/pdf",
                headers={"Content-Disposition": f'{disposition}; filename="{report_name}_RutasVenezuela.pdf"'},
            )

        html_text = _beautify_jasper_html(out_file.read_text(encoding="utf-8", errors="replace"))
        return Response(html_text, mimetype="text/html; charset=utf-8")
