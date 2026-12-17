#!/usr/bin/env bash
# Checks the templates of this checkout exactly like the CI and like mairie360-api before it
# serves them, and writes a PDF of each template into previews/ (MAIR-1277):
#
#   scripts/preview.sh            # with the API image of dev
#   API_TAG=staging scripts/preview.sh
#
# Needs docker and read access to ghcr.io/mairie360/mairie360-api.
set -euo pipefail
cd "$(dirname "$0")/.."
image="ghcr.io/mairie360/mairie360-api:${API_TAG:-dev}"
mkdir -p previews
chmod 0777 previews
docker pull -q "$image" >/dev/null
docker run --rm --network none --read-only \
  -v "$PWD:/templates:ro" -v "$PWD/previews:/previews" \
  --entrypoint /app/mairie360-api "$image" document-check /templates --out /previews
echo "previews written to previews/"
