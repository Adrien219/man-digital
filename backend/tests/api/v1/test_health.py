from fastapi.testclient import TestClient

from app.main import app

client = TestClient(app)


def test_health_nominal() -> None:
    response = client.get("/api/v1/health")
    assert response.status_code == 200
    assert response.json() == {"status": "ok"}


def test_health_methode_non_autorisee() -> None:
    response = client.post("/api/v1/health")
    assert response.status_code == 405


def test_route_inexistante() -> None:
    response = client.get("/api/v1/inexistante")
    assert response.status_code == 404


def test_docs_openapi_accessible() -> None:
    assert client.get("/docs").status_code == 200
    assert "/api/v1/health" in client.get("/openapi.json").json()["paths"]


def test_cors_origine_autorisee() -> None:
    response = client.get("/api/v1/health", headers={"Origin": "http://localhost"})
    assert response.headers.get("access-control-allow-origin") == "http://localhost"


def test_cors_origine_refusee() -> None:
    response = client.get("/api/v1/health", headers={"Origin": "http://autre-site.example"})
    assert "access-control-allow-origin" not in response.headers


def test_cors_flutter_web_port_quelconque() -> None:
    origin = "http://localhost:53017"
    response = client.get("/api/v1/health", headers={"Origin": origin})
    assert response.headers.get("access-control-allow-origin") == origin


def test_cors_preflight_connexion() -> None:
    origin = "http://127.0.0.1:61234"
    response = client.options(
        "/api/v1/auth/login",
        headers={
            "Origin": origin,
            "Access-Control-Request-Method": "POST",
            "Access-Control-Request-Headers": "content-type",
        },
    )
    assert response.status_code == 200
    assert response.headers.get("access-control-allow-origin") == origin


def test_cors_faux_localhost_refuse() -> None:
    response = client.get("/api/v1/health", headers={"Origin": "http://localhost.evil.example"})
    assert "access-control-allow-origin" not in response.headers
