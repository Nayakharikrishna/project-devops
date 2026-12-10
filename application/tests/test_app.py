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
        response, status = application.internal_error(
            Exception("Test error")
        )

    assert status == 500
    assert response.json["error"] == "Internal Server Error"


def test_dashboard():
    response = application.app.test_client().get("/dashboard")
    assert response.status_code == 200
    assert response.mimetype == "text/html"
    assert b"DevOps Pulse" in response.data
    assert b"Operations Overview" in response.data
    assert b"API Endpoint Monitor" in response.data
    assert b"latency-chart" in response.data


def test_dashboard_css():
    response = application.app.test_client().get(
        "/static/css/dashboard.css"
    )
    assert response.status_code == 200
    assert response.mimetype == "text/css"
    assert b".metrics-grid" in response.data


def test_dashboard_javascript():
    response = application.app.test_client().get(
        "/static/js/dashboard.js"
    )
    assert response.status_code == 200
    assert response.mimetype in (
        "text/javascript",
        "application/javascript"
    )
    assert b"refreshDashboard" in response.data


def test_application_version():
    client = application.app.test_client()

    for endpoint in ("/", "/info", "/api/v1/status"):
        response = client.get(endpoint)
        assert response.status_code == 200
        assert response.json["version"] == "1.1.0"


def test_api_backward_compatibility():
    client = application.app.test_client()

    for endpoint in (
        "/",
        "/health",
        "/ready",
        "/info",
        "/api/v1/status"
    ):
        response = client.get(endpoint)
        assert response.status_code == 200
        assert response.is_json
