#!/bin/sh
set -e

# Unter sudo (Synology) fehlt /usr/local/bin im Suchpfad, dort liegt docker.
PATH="/usr/local/bin:$PATH"
export PATH

cd "$(dirname "$0")/.."

git pull --ff-only

docker compose -f docker-compose.prod.yml up -d --build
docker compose -f docker-compose.prod.yml run --rm migrate

# Wird wegen "set -e" nur erreicht, wenn alle Schritte geklappt haben.
echo "Update erfolgreich abgeschlossen."
