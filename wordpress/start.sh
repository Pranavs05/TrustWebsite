#!/bin/bash
set -euo pipefail

cd "$(dirname "$0")"

if ! command -v docker >/dev/null 2>&1; then
  echo "Docker is required. Install Docker Desktop and try again."
  exit 1
fi

if ! docker info >/dev/null 2>&1; then
  echo "Docker is installed but not running."
  echo "Start Docker Desktop, wait until it is ready, then run ./start.sh again."
  exit 1
fi

echo "Starting WordPress containers..."
docker compose up -d db wordpress

echo "Waiting for database..."
sleep 15

echo "Running WordPress bootstrap..."
docker compose --profile tools run --rm \
  --env-file .env \
  --entrypoint sh \
  wpcli /scripts/setup-wordpress.sh

echo ""
echo "Done. Open http://localhost:8080"
