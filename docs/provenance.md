# Implementation history

The repository retains its [upstream lineage](https://github.com/inno-devops-labs/DevOps-Core-Course).
The original work was split across parallel branches, so a later branch can
omit an earlier implementation. For example, the last snapshot contains the
IPFS notes while the Terraform roots are present in an earlier snapshot.

The table links to the original branch tips and explains how their work
appears on `main`. The consolidated implementation adds tests, changes some
tools and fixes integration issues. Its new commits have curated dates from
July through December 2025. The linked snapshots retain their original
timestamps and authorship.

| Snapshot | Original work | Current implementation |
| --- | --- | --- |
| [lab1 · e029819](https://github.com/Ali12hamdan/devops-delivery-platform/tree/e0298197bbb9d2dbd4eedf964a85f82b2996706b) | Flask time page and tests | [Flask service](../services/python/app.py) |
| [lab2 · c1aaf3b](https://github.com/Ali12hamdan/devops-delivery-platform/tree/c1aaf3b2566f0f4d0a8217c12401b6da45dd231b) | Container packaging | [Non-root multi-stage build](../services/python/Dockerfile) |
| [lab3 · 18fc135](https://github.com/Ali12hamdan/devops-delivery-platform/tree/18fc13512dbbd1b5846cee4a0eff8b693c2f3b30) | Lint, test and build automation | [Verification workflow](../.github/workflows/verify.yml) |
| [lab4 · 39c351a](https://github.com/Ali12hamdan/devops-delivery-platform/tree/39c351a7f53449ffb822cd0375ca34d8d4484774) | Docker, AWS and GitHub provisioning | [Independent Terraform roots](../infra/terraform) |
| [lab5 · b839691](https://github.com/Ali12hamdan/devops-delivery-platform/tree/b839691fb74b452014cc6e27366e597506b8283f) | Docker installation | [Ubuntu role](../infra/ansible/roles/docker/tasks/main.yml) |
| [lab6 · 9357b58](https://github.com/Ali12hamdan/devops-delivery-platform/tree/9357b58109fab87333ee5bb595c3eb1a50cc3f8a) | Application rollout | [Shared deployment role](../infra/ansible/roles/clock/tasks/main.yml) |
| [lab7 · 1deea8e](https://github.com/Ali12hamdan/devops-delivery-platform/tree/1deea8e43b612f662c4824ab11c0ca69dfc42e04) | Promtail, Loki and Grafana | [Alloy log collector](../observability/config.alloy) |
| [lab8 · 76f94e5](https://github.com/Ali12hamdan/devops-delivery-platform/tree/76f94e5ea35be687026321a25dcf7e5f165575fb) | Prometheus scrapes and visit tracking | [Scrape targets](../observability/prometheus.yml) and [dashboard](../observability/clock.json) |
| [lab9 · 8af0c7f](https://github.com/Ali12hamdan/devops-delivery-platform/tree/8af0c7fc786dd7c7347e7547260d50ac11567769) | Go and Flask Deployments, Services and Ingress | [Go service](../services/go/main.go) and [network templates](../deploy/chart/templates/network.yaml) |
| [lab10 · 450d70b](https://github.com/Ali12hamdan/devops-delivery-platform/tree/450d70ba674a604fbdf46db8b58597eabc5a2569) | Helm packaging and reusable templates | [Chart helpers](../deploy/chart/templates/_helpers.tpl) |
| [lab11 · 9084e4b](https://github.com/Ali12hamdan/devops-delivery-platform/tree/9084e4b3a9086c0b6378009f874db0aa1590e006) | Secret handling and Vault injection | [Optional Vault annotations](../deploy/chart/templates/python.yaml) |
| [lab12 · 317b617](https://github.com/Ali12hamdan/devops-delivery-platform/tree/317b61706ba3a518e423c184c3e4489ee1708251) | ConfigMaps and environment configuration | [Visit database configuration](../deploy/chart/templates/python.yaml) |
| [lab13 · dcecfee](https://github.com/Ali12hamdan/devops-delivery-platform/tree/dcecfee6d82f6a64594d7b4e73f8758e1992533c) | Argo CD development and production environments | [ApplicationSet](../deploy/argocd.yaml) |
| [lab14 · a354c63](https://github.com/Ali12hamdan/devops-delivery-platform/tree/a354c637bbc4936d89f88d2e58cd0218a87ed1c7) | StatefulSets and volume persistence | [Pod replacement test](../scripts/cluster.sh) |
| [lab15 · 2d4345b](https://github.com/Ali12hamdan/devops-delivery-platform/tree/2d4345b3f7619ab0a6b5de64f6571be0e810329b) | Cluster monitoring | [ServiceMonitor](../deploy/chart/templates/network.yaml) and [storage check](../deploy/chart/templates/python.yaml) |
| [lab16 · 25867c9](https://github.com/Ali12hamdan/devops-delivery-platform/tree/25867c901d4078ab436ee287595c6fdeaf8fe509) | IPFS node and content addressing | [Offline clock](../deploy/ipfs) and [retrieval check](../scripts/ipfs.sh) |

## What changed during consolidation

- The HTTP ports now match across application code, image health checks,
  Compose, Prometheus and Kubernetes. Probes use a separate endpoint so they
  never add page views.
- A SQLite transaction replaces the read-modify-write text file. The Go
  server uses an atomic counter and embedded timezone data.
- The single chart replaces parallel charts and hand-maintained copies of
  rendered manifests. The deployment roles use the same Compose definition
  as local development.
- The new branch excludes account screenshots, old state files, provider
  binaries, local visit data and encrypted sample payloads. Treat the older
  snapshots as historical records. They remain intact for review.
