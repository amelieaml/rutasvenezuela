import math
import re
from datetime import date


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


def parse_int(value, field: str, *, required: bool = False, default=None):
    """Convierte un valor a int validando vacios, formato y decimales."""
    if value is None or (isinstance(value, str) and not value.strip()):
        if required:
            raise InvalidPayload(f"El campo '{field}' es obligatorio.")
        return default
    try:
        if isinstance(value, bool):
            raise ValueError
        if isinstance(value, float) and not value.is_integer():
            raise ValueError
        result = int(value)
    except (TypeError, ValueError):
        raise InvalidPayload(f"El campo '{field}' debe ser un entero.") from None
    return result


def parse_date(value, field: str, *, required: bool = False, default=None):
    """Valida una fecha ISO estricta (YYYY-MM-DD) y devuelve un date."""
    if value is None or (isinstance(value, str) and not value.strip()):
        if required:
            raise InvalidPayload(f"El campo '{field}' es obligatorio.")
        return default
    text = value.strip() if isinstance(value, str) else ""
    if not re.fullmatch(r"\d{4}-\d{2}-\d{2}", text):
        raise InvalidPayload(f"El campo '{field}' debe tener formato YYYY-MM-DD.")
    try:
        return date.fromisoformat(text)
    except ValueError:
        raise InvalidPayload(f"El campo '{field}' no es una fecha valida.") from None


def validate_doc_identidad(value: str) -> str:
    """Valida y normaliza una cédula o pasaporte venezolano."""
    doc = value.strip().upper()
    if not re.fullmatch(r"[VEP]-\d{8}", doc):
        raise InvalidPayload(
            "La cédula o pasaporte debe tener formato V-, E- o P- seguido de 8 dígitos "
            "(por ejemplo, V-12345678)."
        )
    return doc


def validate_cod_licencia(value: str) -> str:
    cod_licencia = value.strip().upper()
    if not re.fullmatch(r"LIC-\d{3}", cod_licencia):
        raise InvalidPayload("El código de licencia debe tener formato LIC-123.")
    return cod_licencia


def validate_nro_registro(value: str) -> str:
    nro_registro = value.strip().upper()
    if not re.fullmatch(r"RTN-\d{4}", nro_registro):
        raise InvalidPayload("El número de registro debe tener formato RTN-1234.")
    return nro_registro


def validate_rif_comercio(value: str) -> str:
    rif = value.strip().upper()
    if not re.fullmatch(r"J-\d{9}", rif):
        raise InvalidPayload("El RIF del comercio debe tener formato J-123456789.")
    return rif


def validate_rif_institucion(value: str) -> str:
    rif = value.strip().upper()
    if not re.fullmatch(r"G-\d{9}", rif):
        raise InvalidPayload("El RIF institucional debe tener formato G-123456789.")
    return rif
