# DevOps Delivery Platform

[![Verify](https://github.com/Ali12hamdan/devops-delivery-platform/actions/workflows/verify.yml/badge.svg?branch=main)](https://github.com/Ali12hamdan/devops-delivery-platform/actions/workflows/verify.yml)
[![License](https://img.shields.io/badge/license-MIT-396059.svg)](NOTICE.md)

Two services show the same Moscow clock. **Flask** keeps a persistent visit
count in SQLite. **Go** scales independently and keeps only a process counter.
Run them side by side, trace a request through Grafana, then replace a Kubernetes
pod and check which state survives.

[![Flask clock with the Moscow skyline](docs/images/clock.png)](docs/operations.md)

## Run locally

Start with Docker Compose, GNU Make and Python 3.12. The first run builds both images.

```sh
git clone https://github.com/Ali12hamdan/devops-delivery-platform.git
cd devops-delivery-platform
make up
make smoke
```

Open [Flask on port 5000](http://127.0.0.1:5000) and
[Go on port 8080](http://127.0.0.1:8080). Each serves `/api/time`,
`/healthz` and `/metrics`. Flask also serves `/visits`.
Health checks and metrics scrapes never add visits.

## Follow a request

```sh
make observe telemetry
make traffic
```

Watch [Grafana](http://127.0.0.1:3000/d/moscow-clock) during the three-minute
traffic sample. The dashboard shows target health, page counts, request rates
and the matching log lines. Stop the stack with `make down`. The Flask
database remains in its Docker volume.

[![Grafana dashboard showing both services and their request logs](docs/images/dashboard.png)](docs/operations.md#read-the-dashboard)

```mermaid
flowchart LR
    Browser --> Flask
    Browser --> Go
    Flask --> DB[("SQLite")]
    Flask -->|metrics| Prometheus
    Go -->|metrics| Prometheus
    Flask -->|syslog| Alloy
    Go -->|syslog| Alloy
    Alloy --> Loki
    Loki --> Grafana
    Prometheus --> Grafana
```

## Explore the implementation

| Area | What to inspect | Reproduce it |
| --- | --- | --- |
| [Services](services) | Deterministic time tests, concurrent updates and the Go race detector | `make setup lint test` |
| [Operations](docs/operations.md) | Request tracing, an outage drill and recovery | `make observe telemetry` |
| [Infrastructure](docs/infrastructure.md) | Mocked AWS, Docker and GitHub plans, plus Ansible deployment roles | `make terraform ansible` |
| [Kubernetes](docs/kubernetes.md) | Helm, service discovery, storage, autoscaling and pod replacement | `make chart cluster` |
| [GitOps](deploy/argocd.yaml) | An Argo CD ApplicationSet for development and production | `make render` to inspect the base resources |
| [Offline clock](deploy/ipfs) | Content addressing and byte-for-byte retrieval in an isolated IPFS node | `make ipfs` |

The [verification workflow](.github/workflows/verify.yml) runs in four jobs.
It tests local containers and a disposable cluster without cloud credentials.
Each guide lists its tools and setup. Run `make help` for all targets.

[Watch the terminal demo](docs/images/demo.gif) ·
[Trace all 16 original branches](docs/provenance.md) ·
[License and attribution](NOTICE.md)
