#!/bin/sh
# Supply an existing directory on a separate, protected backup volume.
set -eu
cd "$(dirname "$0")"
dest=${1:?supply a backup directory outside the app volume}
test -d "$dest"
umask 077
exec 9>.update.lock
flock -n 9
name="outpost-$(date -u +%Y%m%dT%H%M%SZ).sqlite"
source="/app/data/snapshots/$name"
docker compose exec -T app node scripts/backup.mjs backup "$source"
test ! -e "$dest/$name"
docker compose exec -T app cat "$source" > "$dest/$name.partial"
expected=$(docker compose exec -T app sha256sum "$source" | cut -d ' ' -f1)
actual=$(sha256sum "$dest/$name.partial" | cut -d ' ' -f1)
test "$actual" = "$expected"
mv "$dest/$name.partial" "$dest/$name"
printf '%s\n' "$dest/$name"
