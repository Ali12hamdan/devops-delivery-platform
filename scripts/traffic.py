"""Generate a small, repeatable traffic pattern for the local Grafana panels."""

import math
import os
import statistics
import time
from urllib.request import urlopen


def main():
    services = [
        ("python", os.getenv("PYTHON_PORT", "5000"), 5, 3),
        ("go", os.getenv("GO_PORT", "8080"), 8, 2),
    ]
    samples = {name: [] for name, *_ in services}
    print("Sending page views to the two local clocks for about three minutes.")
    for step in range(90):
        for name, port, period, amplitude in services:
            requests = round(amplitude * (1 + math.sin(step / period)))
            for _ in range(requests):
                start = time.perf_counter()
                with urlopen(f"http://127.0.0.1:{port}/", timeout=5) as response:
                    response.read()
                samples[name].append((time.perf_counter() - start) * 1000)
        time.sleep(2)

    print("Service    Requests    Median       p95")
    for name, values in samples.items():
        median = statistics.median(values)
        p95 = statistics.quantiles(values, n=100, method="inclusive")[94]
        print(f"{name:8} {len(values):>8} {median:>9.2f} ms {p95:>7.2f} ms")


if __name__ == "__main__":
    main()
