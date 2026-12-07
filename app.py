import os
from dotenv import load_dotenv
from flask import Flask, jsonify, request, send_from_directory
from backend.authz import enforce_api_security
from backend.db import OracleDatabaseError, OracleUnavailableError, db
from backend.routes import ALL_BLUEPRINTS
from backend.validation import InvalidPayload

load_dotenv()

app = Flask(__name__, static_folder="public", static_url_path="")
app.secret_key = os.getenv("FLASK_SECRET_KEY", "rutasvenezuela-dev-secret-key-2026")
app.before_request(enforce_api_security)

for bp in ALL_BLUEPRINTS:
    app.register_blueprint(bp)


@app.get("/api/health")
def health():
    force_retry = request.args.get("retry") == "1"
    return jsonify(db.get_status(force_retry=force_retry))


@app.get("/")
def index():
    return send_from_directory("public", "index.html")


@app.errorhandler(OracleDatabaseError)
def handle_oracle_db_error(err: OracleDatabaseError):
    payload = {"statusCode": err.status_code, "message": err.message}
    if err.ora_code:
        payload["oraCode"] = err.ora_code
    return jsonify(payload), err.status_code


@app.errorhandler(OracleUnavailableError)
def handle_oracle_unavailable(err: OracleUnavailableError):
    return jsonify({"statusCode": 503, "message": err.message}), 503


@app.errorhandler(InvalidPayload)
def handle_invalid_payload(err: InvalidPayload):
    return jsonify({"statusCode": 400, "message": str(err)}), 400


if __name__ == "__main__":
    port = int(os.getenv("PORT", "3000"))
    print(f"\nRutasVenezuela (M1 + M2 + M3 - Flask) corriendo en: http://localhost:{port}\n")
    app.run(host="127.0.0.1", port=port, debug=True)
