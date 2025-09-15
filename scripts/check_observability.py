"""Prove a local request reaches Prometheus and Loki through Grafana."""

import json
import os
import time
from urllib.error import URLError
from urllib.parse import urlencode
from urllib.request import urlopen


def query(url, **params):
    if params:
        url += "?" + urlencode(params)
    with urlopen("http://127.0.0.1:3000/api/" + url, timeout=5) as response:
        return json.load(response)


def verify(start):
    dashboard = query("dashboards/uid/moscow-clock")
    assert len(dashboard["dashboard"]["panels"]) == 4, "dashboard missing"
    proxy = "datasources/proxy/uid/"
    up = query(proxy + "metrics/api/v1/query", query="up")
    jobs = {
        row["metric"]["job"] for row in up["data"]["result"] if row["value"][1] == "1"
    }
    assert jobs == {"go", "python"}, f"healthy targets: {jobs}"
    logs = query(
        proxy + "logs/loki/api/v1/query_range",
        query='{job="clock"} |= "GET / 200"',
        start=start,
    )
    services = {row["stream"]["service"] for row in logs["data"]["result"]}
    assert services == jobs, f"services with logs: {services}"


if __name__ == "__main__":
    start = time.time_ns()
    for attempt in range(20):
        try:
            if attempt % 4 == 0:
                for port in [
                    os.getenv("GO_PORT", "8080"),
                    os.getenv("PYTHON_PORT", "5000"),
                ]:
                    with urlopen(f"http://127.0.0.1:{port}/", timeout=5) as page:
                        page.read()
            verify(start)
            print("Grafana dashboard, both Prometheus targets and fresh Loki logs OK")
            break
        except (URLError, TimeoutError, AssertionError, KeyError) as error:
            if attempt == 19:
                raise
            print(f"Waiting for telemetry ({error})")
            time.sleep(3)
