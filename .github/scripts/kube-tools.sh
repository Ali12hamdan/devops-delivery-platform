#!/usr/bin/env bash
# Pinned Linux amd64 binaries for the disposable GitHub runner.
set -euo pipefail
dest="$RUNNER_TEMP/clock-tools"
mkdir -p "$dest"
cd "$dest"

download() {
  curl -fsSL --retry 3 "$1" -o "$2"
  echo "$3  $2" | sha256sum --check
}

download https://get.helm.sh/helm-v3.19.0-linux-amd64.tar.gz helm.tgz \
  a7f81ce08007091b86d8bd696eb4d86b8d0f2e1b9f6c714be62f82f96a594496
tar -xzf helm.tgz --strip-components=1 linux-amd64/helm
download https://github.com/yannh/kubeconform/releases/download/v0.7.0/kubeconform-linux-amd64.tar.gz kubeconform.tgz \
  c31518ddd122663b3f3aa874cfe8178cb0988de944f29c74a0b9260920d115d3
tar -xzf kubeconform.tgz kubeconform
download https://kind.sigs.k8s.io/dl/v0.31.0/kind-linux-amd64 kind \
  eb244cbafcc157dff60cf68693c14c9a75c4e6e6fedaf9cd71c58117cb93e3fa
download https://dl.k8s.io/release/v1.35.1/bin/linux/amd64/kubectl kubectl \
  36e2f4ac66259232341dd7866952d64a958846470f6a9a6a813b9117bd965207
chmod +x kind kubectl
echo "$dest" >> "$GITHUB_PATH"
