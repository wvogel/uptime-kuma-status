#!/usr/bin/env bash
set -euo pipefail

cd "$DEPLOY_PATH"
git fetch --tags --force origin main
git reset --hard origin/main

# DEPLOY_IMAGE names the repository the pipeline pushes a release's image to
# (registry/path, no tag). It comes from the environment or from .env. With
# it, the image is pulled instead of built here, and the stack keeps running
# until the new image has arrived. Without it, the image is built on the spot
# as before. docker-compose.yml always runs uptime-status:latest, so a
# `docker compose up -d` by hand stays on the release that was rolled out.
image="${DEPLOY_IMAGE:-$(sed -n 's/^DEPLOY_IMAGE=//p' .env 2>/dev/null | tail -n 1 || true)}"
release=""
if [ -n "$image" ]; then
    # The latest release on main; images exist for tags vX.Y.Z only.
    version="$(git tag --merged HEAD --sort=-v:refname |
        awk '/^v[0-9]+\.[0-9]+\.[0-9]+$/ && !v { v = $0 } END { print v }')"
    if [ -z "$version" ]; then
        echo "No release tag vX.Y.Z on main" >&2
        exit 1
    fi
    release="$image:$version"
    echo "Pulling $release..."
    # A pull that fails ends the rollout here, before anything is stopped.
    docker pull "$release"
    docker tag "$release" uptime-status:latest
    docker compose down --remove-orphans
else
    docker compose down --remove-orphans
    docker compose build --no-cache
fi
mkdir -p data/logos &&
chown -R 1000:1000 data/ &&
docker compose up -d --remove-orphans --no-build

if [ -n "$image" ]; then
    # Drop the images of earlier releases.
    docker images --format '{{.Repository}}:{{.Tag}}' "$image" |
        { grep -vxF "$release" || true; } |
        while read -r old; do docker rmi "$old" >/dev/null 2>&1 || true; done
fi
