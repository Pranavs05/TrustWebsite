#!/bin/bash
set -euo pipefail

cd "$(dirname "$0")"

if ! docker info >/dev/null 2>&1; then
  echo "Start Docker Desktop first."
  exit 1
fi

docker compose down
