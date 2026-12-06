import os
from contextlib import contextmanager
from flask import g, has_request_context
import oracledb
from dotenv import load_dotenv


class OracleDatabaseError(Exception):
    def __init__(self, status_code: int, message: str, ora_code: str | None = None):
        super().__init__(message)
        self.status_code = status_code
        self.message = message
        self.ora_code = ora_code


class OracleUnavailableError(Exception):
    def __init__(self, message: str):
        super().__init__(message)
        self.message = message


class OracleManager:
    def __init__(self):
        self._pool: oracledb.ConnectionPool | None = None
        self._last_error: str | None = None
        self._last_env_mtime: float | None = None

    def _env_path(self) -> str:
        return os.path.join(os.getcwd(), ".env")

    def _load_config(self) -> dict[str, str]:
        env_path = self._env_path()
        if os.path.exists(env_path):
            load_dotenv(env_path, override=True)
        return {
            "user": os.getenv("DB_USER", "").strip(),
            "password": os.getenv("DB_PASSWORD", "").strip(),
            "dsn": os.getenv("DB_CONNECT_STRING", "localhost:1521/XEPDB1").strip(),
        }

    def _current_env_mtime(self) -> float | None:
        p = self._env_path()
        return os.path.getmtime(p) if os.path.exists(p) else None

    def try_init_pool(self, force_retry: bool = False) -> bool:
        if self._pool is not None:
            return True

        mtime = self._current_env_mtime()
        # Evita reintentos repetidos si fallo por credenciales y .env no ha cambiado (previene ORA-28000)
        if not force_retry and self._last_error is not None and mtime == self._last_env_mtime:
            return False

        self._last_env_mtime = mtime
        cfg = self._load_config()

        if (
            not cfg["user"]
            or cfg["user"] == "TU_USUARIO_ORACLE"
            or not cfg["password"]
            or cfg["password"] == "TU_PASSWORD_ORACLE"
        ):
            self._last_error = (
                "Configura DB_USER, DB_PASSWORD y DB_CONNECT_STRING en el archivo .env para conectar con Oracle."
            )
            return False

        try:
            self._pool = oracledb.create_pool(
                user=cfg["user"],
                password=cfg["password"],
                dsn=cfg["dsn"],
                min=1,
                max=6,
                increment=1,
            )
            self._last_error = None
            return True
        except oracledb.Error as err:
            self._pool = None
            self._last_error = str(err).splitlines()[0]
            return False

    def get_status(self, force_retry: bool = False) -> dict:
        cfg = self._load_config()
        if not self.try_init_pool(force_retry=force_retry):
            return {
                "connected": False,
                "connectString": cfg["dsn"],
                "message": self._last_error or "No conectado a Oracle.",
            }
        try:
            with self.connection() as conn:
                with conn.cursor() as cur:
                    cur.execute("SELECT 1 FROM DUAL")
                    cur.fetchone()
            return {
                "connected": True,
                "connectString": cfg["dsn"],
                "user": cfg["user"],
                "message": "Conexion activa con Oracle Database",
            }
        except oracledb.Error as err:
            self._last_error = str(err).splitlines()[0]
            return {
                "connected": False,
                "connectString": cfg["dsn"],
                "message": self._last_error,
            }

    @contextmanager
    def connection(self):
        if not self.try_init_pool():
            raise OracleUnavailableError(
                self._last_error or "Base de datos Oracle no configurada o fuera de linea."
            )
        conn = self._pool.acquire()
        client_id = g.get("rv_client_identifier") if has_request_context() else None
        cid_applied = False
        if client_id:
            try:
                with conn.cursor() as cur:
                    cur.execute("BEGIN DBMS_SESSION.SET_IDENTIFIER(:cid); END;", {"cid": client_id})
                cid_applied = True
            except oracledb.Error:
                pass
        try:
            yield conn
        finally:
            if cid_applied:
                try:
                    with conn.cursor() as cur:
                        cur.execute("BEGIN DBMS_SESSION.CLEAR_IDENTIFIER; END;")
                except oracledb.Error:
                    pass
            self._pool.release(conn)

    @contextmanager
    def transaction(self):
        """Ejecuta multiples sentencias PL/SQL en una sola transaccion con rollback y traduccion de errores."""
        try:
            with self.connection() as conn:
                try:
                    yield conn
                    conn.commit()
                except Exception:
                    conn.rollback()
                    raise
        except oracledb.DatabaseError as err:
            raise self._translate_error(err) from err

    def query(self, sql: str, binds: dict | None = None) -> list[dict]:
        try:
            with self.connection() as conn:
                with conn.cursor() as cur:
                    cur.execute(sql, binds or {})
                    if not cur.description:
                        return []
                    cols = [d[0] for d in cur.description]
                    return [dict(zip(cols, row)) for row in cur.fetchall()]
        except oracledb.DatabaseError as err:
            raise self._translate_error(err) from err

    def execute(self, sql: str, binds: dict | None = None, auto_commit: bool = True) -> None:
        try:
            with self.connection() as conn:
                with conn.cursor() as cur:
                    cur.execute(sql, binds or {})
                if auto_commit:
                    conn.commit()
        except oracledb.DatabaseError as err:
            raise self._translate_error(err) from err

    @staticmethod
    def _translate_error(err: oracledb.DatabaseError) -> OracleDatabaseError:
        err_obj = err.args[0] if err.args else None
        code = getattr(err_obj, "code", None)
        raw_msg = getattr(err_obj, "message", str(err))
        first_line = raw_msg.splitlines()[0]
        if first_line.startswith("ORA-"):
            parts = first_line.split(":", 1)
            if len(parts) == 2:
                first_line = parts[1].strip()

        friendly = first_line
        if code == 1:
            friendly = "Ya existe un registro con ese identificador o clave unica."
        elif code == 2290:
            friendly = f"Validacion de campo incumplida ({first_line})."
        elif code == 2291:
            friendly = "Referencia invalida: uno de los registros relacionados no existe en la base de datos."
        elif code == 2292:
            friendly = "No se puede modificar o eliminar porque existen registros relacionados."

        ora_code = f"ORA-{code:05d}" if isinstance(code, int) else None
        status = 400 if (isinstance(code, int) and 20000 <= code <= 20999) else 422
        return OracleDatabaseError(status, friendly, ora_code)


db = OracleManager()
