import math


class InvalidPayload(ValueError):
    """Datos de entrada invalidos; se traduce a HTTP 400."""


def parse_float(value, field: str, *, required: bool = False, default=None):
    """Convierte un valor a float validando vacios, formato y valores finitos."""
    if value is None or (isinstance(value, str) and not value.strip()):
        if required:
            raise InvalidPayload(f"El campo '{field}' es obligatorio.")
        return default
    try:
        result = float(value)
    except (TypeError, ValueError):
        raise InvalidPayload(f"El campo '{field}' debe ser numerico.") from None
    if not math.isfinite(result):
        raise InvalidPayload(f"El campo '{field}' debe ser un numero finito.")
    return result
