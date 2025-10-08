#!/usr/bin/env bash
# Exercise the packaged images without reading or changing the user's kubeconfig.
set -euo pipefail
tmp=$(mktemp -d)
export KUBECONFIG="$tmp/config"
cluster="clock-$(basename "$tmp" | tr '[:upper:]' '[:lower:]' | tr -dc 'a-z0-9')"

cleanup() {
  kind delete cluster --name "$cluster"
  rm -f "$KUBECONFIG"
  rmdir "$tmp"
}
trap cleanup EXIT

kind create cluster --name "$cluster" --kubeconfig "$KUBECONFIG" --wait 120s
kind load docker-image --name "$cluster" clock-go:local clock-python:local
helm install clock deploy/chart --wait --timeout 120s
helm test clock --logs --timeout 60s

# Use the in-pod client so the persistence test needs no host ports.
request() {
  kubectl exec clock-python-0 -c python -- python -c \
    "from urllib.request import urlopen; print(urlopen('http://127.0.0.1:5000/$1', timeout=5).read().decode())"
}
request '' >/dev/null
before=$(request visits)
kubectl delete pod clock-python-0 --wait
kubectl rollout status statefulset/clock-python --timeout=90s
kubectl wait --for=condition=Ready pod/clock-python-0 --timeout=60s
after=$(request visits)
test "$before" = "$after"
echo "Visits survived pod replacement: $after"
