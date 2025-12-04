# Running and observing the clocks

The fastest path uses GNU Make, Docker with Compose v2 or newer and Python 3.12
with a timezone database. Run these commands from the repository root. The
services bind to loopback. A first build needs internet access to pull images
and Python packages.

```sh
make up
make smoke
make observe
make telemetry
```

Open [Flask](http://127.0.0.1:5000), [Go](http://127.0.0.1:8080),
[Grafana](http://127.0.0.1:3000/d/moscow-clock) or
[Prometheus](http://127.0.0.1:9090/targets). If an application port is occupied,
export `PYTHON_PORT` or `GO_PORT` before starting the stack. The monitoring
overlay also reserves ports 3000, 9090 and UDP 1514.

![Live API, persistent visits and monitoring checks](images/demo.gif)

The recording uses the default ports. With curl, DejaVu Sans Mono and
[agg](https://github.com/asciinema/agg) installed, `make recording` writes a new
capture to `build/demo.gif`. It runs the requests shown and pauses between them
for readability.

## Follow one request

| Request | Flask | Go | Side effect |
| --- | --- | --- | --- |
| `GET /` | HTML with visit count | HTML | Increments the service counter and writes an access log |
| `GET /api/time` | JSON | JSON | Reads the server clock |
| `GET /healthz` | JSON | JSON | Checks HTTP availability |
| `GET /metrics` | Prometheus text | Prometheus text | Reads the process counter |
| `GET /visits` | JSON | 404 | Reads Flask's persistent total |

The HTML contains a server-rendered time in `Europe/Moscow`. JavaScript advances
that sample using elapsed time. Reloading fetches a new sample. The visit
counter measures page requests, so leaving a tab open adds no traffic.

```sh
curl -fsS localhost:5000/visits
curl -fsS -o /dev/null localhost:5000/
curl -fsS localhost:5000/visits
curl -fsS localhost:5000/metrics | grep '^app_requests_total '
```

Only a home-page GET increments the counters. Prometheus starts from zero
after a process restart. SQLite retains the Flask total in a named volume.
One Gunicorn process uses four threads and a transaction per visit. A
concurrency test checks that forty requests across eight threads lose no updates.
Run `make smoke` without competing page views because it checks exact deltas.

## Read the dashboard

![Grafana with scrape health, total requests, rates and Loki access logs](images/dashboard.png)

Run `make traffic` to populate the charts. It sends small waves of requests
for roughly three minutes, then prints the median and 95th percentile of
client-observed response times. Each sample includes a new loopback connection
and the entire page response. The two traffic patterns intentionally differ so
both curves are easy to see. Use the timings to inspect this local run only.

| Question | Query | Expected result |
| --- | --- | --- |
| Is the scraper reaching each app? | `up{job=~"go\|python"}` | Two series with value 1 |
| How fast are pages being requested? | `rate(app_requests_total[1m])` | Per-second rate for each service |
| Which requests reached Flask? | `{job="clock",service="python"} \|= "GET / 200"` | Matching Loki entries |

The Compose overlay sends only the clock containers' syslog messages to
Alloy. Loki and Alloy stay on the Compose network apart from the loopback
UDP listener. UDP can lose events, especially during startup. The metrics
counter is the better source for totals. Grafana allows local anonymous viewing.
Use the stack on a trusted workstation with a local Docker daemon.

## Try a failure and recover

With the monitoring stack running, stop the Go container with
`docker compose stop go`. Check the [targets](http://127.0.0.1:9090/targets)
and [alerts](http://127.0.0.1:9090/alerts). After one minute of missed
scrapes, `ClockUnavailable` fires. It tracks scrape reachability. No external
notifications are configured. Run `make observe telemetry` to recover and
verify both data sources.

Use `make down` to stop both profiles. The visit volume remains available for
the next start. Treat the monitoring data as disposable.

## Test or run the services directly

Install Python 3.12 with venv support, Go 1.24 or newer and a C compiler for
the race detector. Docker Compose is used for the configuration check.

```sh
make setup
make lint test
(cd services/python && ../../.venv/bin/python app.py)
# In another terminal
(cd services/go && go run .)
```

Both services resolve their shared assets relative to their service directory.
The direct Go server listens on all interfaces. Prefer Compose for loopback-only
access. The direct Flask run stores visits under `services/python/data/`.

## Verify the IPFS edition

`make ipfs` copies the [standalone page](../deploy/ipfs/index.html) and its
assets into `build/site/`, starts Kubo with networking disabled, adds the
directory, retrieves all four files and compares their bytes. The CID is saved
to `build/site.cid`. The temporary node exits at the end of the run. There is
no external pin or public gateway dependency.

Open `build/site/index.html` directly. It uses the browser's timezone data
to display Moscow and local time. No HTTP service or visit database is required.
