"""Moscow clock with per-instance, persistent visit counts."""

import os
import sqlite3
from contextlib import closing
from datetime import datetime
from pathlib import Path
from zoneinfo import ZoneInfo

from flask import Flask, Response, render_template, request
from prometheus_client import (
    CONTENT_TYPE_LATEST,
    CollectorRegistry,
    Counter,
    generate_latest,
)

MOSCOW = ZoneInfo("Europe/Moscow")


def moscow_time():
    return datetime.now(MOSCOW).strftime("%H:%M:%S")


def create_app(database=None, clock=moscow_time):
    app = Flask(__name__, static_folder="../web", static_url_path="/assets")
    path = Path(database or os.getenv("VISITS_DB", "data/visits.sqlite3"))
    path.parent.mkdir(parents=True, exist_ok=True)
    with closing(sqlite3.connect(path)) as db, db:
        db.execute(
            "CREATE TABLE IF NOT EXISTS visits (id INTEGER PRIMARY KEY, n INTEGER NOT NULL)"
        )
        db.execute("INSERT OR IGNORE INTO visits VALUES (1, 0)")

    # Each worker is a separate process. Run one threaded worker per container.
    registry = CollectorRegistry()
    requests = Counter(
        "app_requests_total", "Successful GET requests to /", registry=registry
    )

    def visit_count(increment=False):
        with closing(sqlite3.connect(path, timeout=10)) as db, db:
            if increment:
                db.execute("UPDATE visits SET n = n + 1 WHERE id = 1")
            return db.execute("SELECT n FROM visits WHERE id = 1").fetchone()[0]

    @app.get("/")
    def home():
        get = request.method == "GET"
        visits = visit_count(increment=get)
        page = render_template("index.html", current_time=clock(), visits=visits)
        if get:
            requests.inc()
        return Response(page, headers={"Cache-Control": "no-store"})

    @app.get("/api/time")
    def time_api():
        return (
            {"service": "python", "timezone": MOSCOW.key, "time": clock()},
            200,
            {"Cache-Control": "no-store"},
        )

    @app.get("/visits")
    def visits():
        return {"visits": visit_count()}

    @app.get("/healthz")
    def health():
        return {"status": "ok"}

    @app.get("/metrics")
    def metrics():
        return Response(generate_latest(registry), content_type=CONTENT_TYPE_LATEST)

    return app


if __name__ == "__main__":
    create_app().run(port=5000)
