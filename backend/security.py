import hmac
from werkzeug.security import check_password_hash, generate_password_hash

# PBKDF2-SHA256 con 600,000 iteraciones y sal de 8 caracteres genera hashes de 94 caracteres,
# compatibles con Usuario.contrasena VARCHAR2(100) en Oracle.
HASH_METHOD = "pbkdf2:sha256:600000"
SALT_LENGTH = 8
HASH_PREFIXES = ("pbkdf2:", "scrypt:", "$2a$", "$2b$")


def hash_password(plain: str) -> str:
    """Genera un hash seguro PBKDF2-SHA256 compatible con VARCHAR2(100)."""
    if not isinstance(plain, str) or not plain:
        raise ValueError("La contraseña no puede estar vacía.")
    return generate_password_hash(plain, method=HASH_METHOD, salt_length=SALT_LENGTH)


def is_hashed(stored: str | None) -> bool:
    """Indica si una contraseña almacenada ya tiene formato de hash."""
    if not stored:
        return False
    return stored.startswith(HASH_PREFIXES)


def verify_password(plain: str, stored: str | None) -> tuple[bool, bool]:
    """Verifica una contraseña plana contra el valor en BD.

    Devuelve (valida, necesita_rehash). Si la fila heredada estaba en texto plano,
    valida usando comparacion en tiempo constante y marca necesita_rehash=True
    para actualizarla a PBKDF2-SHA256 al iniciar sesion.
    """
    if not plain or not stored:
        return False, False
    if is_hashed(stored):
        return check_password_hash(stored, plain), False
    return hmac.compare_digest(stored, plain), True
