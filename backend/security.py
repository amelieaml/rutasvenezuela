import hmac
from werkzeug.security import check_password_hash, generate_password_hash

HASH_METHOD = "pbkdf2:sha256:600000"
SALT_LENGTH = 8
HASH_PREFIXES = ("pbkdf2:", "scrypt:", "$2a$", "$2b$")


def hash_password(plain: str) -> str:
    if not isinstance(plain, str) or not plain:
        raise ValueError("La contraseña no puede estar vacía.")
    return generate_password_hash(plain, method=HASH_METHOD, salt_length=SALT_LENGTH)


def is_hashed(stored: str | None) -> bool:
    if not stored:
        return False
    return stored.startswith(HASH_PREFIXES)


def verify_password(plain: str, stored: str | None) -> tuple[bool, bool]:
    if not plain or not stored:
        return False, False
    if is_hashed(stored):
        return check_password_hash(stored, plain), False
    return hmac.compare_digest(stored, plain), True
