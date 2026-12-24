from fastapi.testclient import TestClient


def test_register_login_refresh_nominal(client: TestClient) -> None:
    payload = {"phone_number": "+243811111111", "password": "secret123", "role": "member"}
    r = client.post("/api/v1/auth/register", json=payload)
    assert r.status_code == 201
    body = r.json()
    assert body["phone_number"] == payload["phone_number"]
    assert body["role"] == "member"

    login_payload = {"phone_number": payload["phone_number"], "password": "secret123"}
    r = client.post("/api/v1/auth/login", json=login_payload)
    assert r.status_code == 200
    tokens = r.json()
    assert "access_token" in tokens and "refresh_token" in tokens

    r = client.post("/api/v1/auth/refresh", json={"refresh_token": tokens["refresh_token"]})
    assert r.status_code == 200
    assert "access_token" in r.json()


def test_login_mauvais_mot_de_passe(client: TestClient) -> None:
    client.post(
        "/api/v1/auth/register",
        json={"phone_number": "+243811111112", "password": "secret123", "role": "member"},
    )
    r = client.post(
        "/api/v1/auth/login",
        json={"phone_number": "+243811111112", "password": "mauvais"},
    )
    assert r.status_code == 401


def test_login_rate_limit(client: TestClient) -> None:
    # 5 tentatives autorisées dans la fenêtre, la 6e doit être bloquée.
    for _ in range(5):
        client.post("/api/v1/auth/login", json={"phone_number": "+243899999999", "password": "x"})
    r = client.post("/api/v1/auth/login", json={"phone_number": "+243899999999", "password": "x"})
    assert r.status_code == 429


def test_admin_route_refusee_pour_membre(client: TestClient, auth_headers_member) -> None:
    r = client.get("/api/v1/admin/ping", headers=auth_headers_member)
    assert r.status_code == 403


def test_admin_route_autorisee_pour_admin(client: TestClient, auth_headers_admin) -> None:
    r = client.get("/api/v1/admin/ping", headers=auth_headers_admin)
    assert r.status_code == 200
    assert r.json()["role"] == "super_admin"
