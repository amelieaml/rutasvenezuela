from .catalogos import bp as catalogos_bp
from .vias_paradas import bp as vias_paradas_bp
from .rutas import bp as rutas_bp
from .incidencias import bp as incidencias_bp
from .recorridos import bp as recorridos_bp

ALL_BLUEPRINTS = [
    catalogos_bp,
    vias_paradas_bp,
    rutas_bp,
    incidencias_bp,
    recorridos_bp,
]
