#!/usr/bin/env bash
# The container has no network and the repository exists only during this run.
set -euo pipefail
mkdir -p build/site
cp deploy/ipfs/{index.html,offline.js} services/web/{clock.css,moscow.svg} build/site/
docker run --rm --network none --read-only --tmpfs /tmp \
  --mount "type=bind,source=$PWD/build/site,target=/source,readonly" \
  --user 10001:10001 --env IPFS_PATH=/tmp/node --entrypoint /bin/sh \
  ipfs/kubo:v0.39.0 -eu -c '
    ipfs init --profile=test >/dev/null
    mkdir /tmp/site
    for name in index.html offline.js clock.css moscow.svg; do
      cp /source/$name /tmp/site/
    done
    cid=$(ipfs add --offline -Qr --cid-version=1 /tmp/site)
    for name in index.html offline.js clock.css moscow.svg; do
      ipfs cat --offline "/ipfs/$cid/$name" > /tmp/retrieved
      cmp /source/$name /tmp/retrieved
    done
    echo "$cid"
  ' | tee build/site.cid
