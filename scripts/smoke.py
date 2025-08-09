"""Check both services on a quiet, local Compose stack using only the stdlib."""

import json
import os
import re
from datetime import datetime
from urllib.request import urlopen
from zoneinfo import ZoneInfo


def get(base, path):
    with urlopen(base + path, timeout=5) as response:
        return response.read().decode()


def count(base):
    metrics = get(base, "/metrics")
    match = re.search(r"^app_requests_total ([0-9.e+]+)$", metrics, re.MULTILINE)
    assert match, metrics
    return float(match[1])


def check(name, port):
    base = f"http://127.0.0.1:{port}"
    initial = count(base)
    assert json.loads(get(base, "/healthz")) == {"status": "ok"}
    data = json.loads(get(base, "/api/time"))
    assert data["service"] == name and data["timezone"] == "Europe/Moscow"
    moment = datetime.strptime(data["time"], "%H:%M:%S").time()
    now = datetime.now(ZoneInfo(data["timezone"]))
    delta = abs(
        (now - datetime.combine(now.date(), moment, now.tzinfo)).total_seconds()
    )
    assert min(delta, 86400 - delta) < 10, data
    assert count(base) == initial
    if name == "python":
        visits = json.loads(get(base, "/visits"))["visits"]
    assert re.search(r"<time>\d\d:\d\d:\d\d</time>", get(base, "/"))
    for asset in ["clock.js", "clock.css", "moscow.svg"]:
        assert get(base, "/assets/" + asset)
    assert count(base) == initial + 1
    if name == "python":
        assert json.loads(get(base, "/visits"))["visits"] == visits + 1
    print(f"{name:6s}  {base}  {data['time']} MSK  health, clock, assets, metrics OK")


if __name__ == "__main__":
    check("python", os.getenv("PYTHON_PORT", "5000"))
    check("go", os.getenv("GO_PORT", "8080"))
