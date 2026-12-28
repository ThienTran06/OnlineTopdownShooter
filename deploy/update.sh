#!/bin/sh
# Run as a privileged operator on the server, after pulling the CI-tested image.
set -eu
cd "$(dirname "$0")"
exec 9>.update.lock
flock -n 9 || exit 0
target=${1:-$(docker compose config --images | grep -v '^caddy:')}
test -n "$target"
docker pull "$target"
next=$(docker image inspect --format '{{index .RepoDigests 0}}' "$target")
current=$(docker compose ps -q app)
old=""
if [ -n "$current" ]; then
    old=$(docker inspect --format '{{.Config.Image}}' "$current")
    if [ "$old" = "$next" ]; then exit 0; fi
    # Pin the actual running image even if latest was just updated.
    old=$(docker image inspect --format '{{index .RepoDigests 0}}' "$(docker inspect --format '{{.Image}}' "$current")")
fi
run_app() {
    OUTPOST_IMAGE="$1" docker compose up -d --no-deps --wait --wait-timeout 80 app
}
docker run --rm --entrypoint /opt/godot "$next" --headless --version
docker compose up -d --no-deps proxy
if [ -n "$old" ]; then
    printf '%s\n' "$old" > .previous-image
    # SIGTERM closes admission, leaves live rooms running through results.
    docker compose stop -t 780 app
    if ! OUTPOST_IMAGE="$old" docker compose run --rm --no-deps app node scripts/backup.mjs backup "/app/data/snapshots/$(date -u +%Y%m%dT%H%M%SZ).sqlite"; then
        run_app "$old"
        exit 1
    fi
fi
if run_app "$next"; then
    printf '%s\n' "$next" > .running-image
else
    if [ -n "$old" ]; then run_app "$old"; fi
    exit 1
fi
