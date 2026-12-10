from flask import Flask, jsonify, render_template
from datetime import datetime, timezone
import os
import platform

app = Flask(__name__)

APP_NAME = "DevOps Pulse"
APP_VERSION = "1.1.0"
ENVIRONMENT = os.getenv("APP_ENV", "development")


@app.route("/", methods=["GET"])
def home():
    return jsonify({
        "application": APP_NAME,
        "version": APP_VERSION,
        "message": "Welcome to DevOps Pulse!",
        "status": "running"
    }), 200


@app.route("/dashboard", methods=["GET"])
def dashboard():
    return render_template(
        "dashboard.html",
        application=APP_NAME,
        version=APP_VERSION
    )


@app.route("/health", methods=["GET"])
def health():
    return jsonify({
        "status": "UP",
        "application": APP_NAME,
        "timestamp": datetime.now(timezone.utc).isoformat()
    }), 200


@app.route("/info", methods=["GET"])
def info():
    return jsonify({
        "application": APP_NAME,
        "version": APP_VERSION,
        "environment": ENVIRONMENT,
        "python_version": platform.python_version(),
        "hostname": platform.node()
    }), 200


@app.route("/ready", methods=["GET"])
def readiness():
    return jsonify({
        "status": "READY",
        "message": "Application is ready to receive traffic"
    }), 200


@app.route("/api/v1/status", methods=["GET"])
def status():
    return jsonify({
        "application": APP_NAME,
        "version": APP_VERSION,
        "environment": ENVIRONMENT,
        "status": "operational",
        "uptime_check": "passed"
    }), 200


@app.errorhandler(404)
def not_found(error):
    return jsonify({
        "error": "Not Found",
        "message": "The requested endpoint does not exist"
    }), 404


@app.errorhandler(500)
def internal_error(error):
    return jsonify({
        "error": "Internal Server Error",
        "message": "Something went wrong"
    }), 500


if __name__ == "__main__":  # pragma: no cover
    app.run(
        host="127.0.0.1",
        port=int(os.getenv("PORT", 5000)),
        debug=False
    )
