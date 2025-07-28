from concurrent.futures import ThreadPoolExecutor
from datetime import UTC, datetime

import pytest

import app


@pytest.fixture
def service(tmp_path):
    return app.create_app(tmp_path / "test.db", clock=lambda: "01:02:03")


def test_clock_and_assets(service):
    client = service.test_client()
    page = client.get("/")
    assert page.status_code == 200
    assert "<h1>Moscow time</h1>" in page.text
    assert "<time>01:02:03</time>" in page.text
    assert "1 visit since" in page.text
    assert client.get("/api/time").json == {
        "time": "01:02:03",
        "timezone": "Europe/Moscow",
        "service": "python",
    }
    for asset in ["clock.css", "clock.js", "moscow.svg"]:
        assert client.get("/assets/" + asset).status_code == 200


def test_timezone_rolls_over_at_midnight():
    utc = datetime(2025, 7, 1, 21, 2, 3, tzinfo=UTC)
    assert utc.astimezone(app.MOSCOW).isoformat() == "2025-07-02T00:02:03+03:00"


def test_only_home_get_counts(service):
    client = service.test_client()
    assert client.get("/healthz").json == {"status": "ok"}
    assert client.get("/missing").status_code == 404
    assert client.post("/").status_code == 405
    client.head("/")
    client.get("/api/time")
    assert "app_requests_total 0.0" in client.get("/metrics").text
    assert client.get("/visits").json == {"visits": 0}
    client.get("/")
    assert client.get("/visits").json == {"visits": 1}
    assert "app_requests_total 1.0" in client.get("/metrics").text


def test_visits_persist_across_app_instances(tmp_path):
    db = tmp_path / "count.db"
    app.create_app(db).test_client().get("/")
    client = app.create_app(db).test_client()
    assert client.get("/visits").json["visits"] == 1
    assert "app_requests_total 0.0" in client.get("/metrics").text


def test_concurrent_visits(service):
    def visit(_):
        assert service.test_client().get("/").status_code == 200

    with ThreadPoolExecutor(max_workers=8) as pool:
        list(pool.map(visit, range(40)))
    assert service.test_client().get("/visits").json["visits"] == 40
