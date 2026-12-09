
import app as application


def test_home():
    response = application.app.test_client().get("/")
    assert response.status_code == 200
    assert response.json["application"] == "DevOps Pulse"


def test_health():
    response = application.app.test_client().get("/health")
    assert response.status_code == 200
    assert response.json["status"] == "UP"


def test_readiness():
    response = application.app.test_client().get("/ready")
    assert response.status_code == 200
    assert response.json["status"] == "READY"


def test_info():
    response = application.app.test_client().get("/info")
    assert response.status_code == 200
    assert "python_version" in response.json


def test_status():
    response = application.app.test_client().get("/api/v1/status")
    assert response.status_code == 200
    assert response.json["status"] == "operational"


def test_invalid_endpoint():
    response = application.app.test_client().get("/invalid")
    assert response.status_code == 404
    assert response.json["error"] == "Not Found"

def test_internal_error():
    with application.app.test_request_context("/"):
        response, status = application.internal_error(Exception("Test error"))

    assert status == 500
    assert response.json["error"] == "Internal Server Error"
