from .catalogos import bp as catalogos_bp
from .vias_paradas import bp as vias_paradas_bp
from .rutas import bp as rutas_bp
from .incidencias import bp as incidencias_bp
from .recorridos import bp as recorridos_bp
from .territorio import bp as territorio_bp
from .hitos import bp as hitos_bp
from .anclajes import bp as anclajes_bp
from .actores import bp as actores_bp
from .experiencias import bp as experiencias_bp
from .credenciales import bp as credenciales_bp
from .evaluaciones import bp as evaluaciones_bp
from .auth import bp as auth_bp
from .jasper_reports import bp as jasper_reports_bp, reportes_bp
from .seguridad import bp as seguridad_bp
from .reportes_sistema import bp as reportes_sistema_bp

ALL_BLUEPRINTS = [
    catalogos_bp,
    vias_paradas_bp,
    rutas_bp,
    incidencias_bp,
    recorridos_bp,
    territorio_bp,
    hitos_bp,
    anclajes_bp,
    actores_bp,
    experiencias_bp,
    credenciales_bp,
    evaluaciones_bp,
    auth_bp,
    jasper_reports_bp,
    reportes_bp,
    seguridad_bp,
    reportes_sistema_bp,
]
