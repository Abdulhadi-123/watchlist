#!/usr/bin/env bash
# Start the local dev stack: Postgres (docker compose) and the Spring Boot backend on port 8081.
# Sets its own JAVA_HOME, PORT, and profile so the result does not depend on your shell environment.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
export JAVA_HOME="${JAVA_HOME:-$HOME/tools/jdk-21.0.13.1+2}"
export PATH="$JAVA_HOME/bin:$PATH"
export PORT=8081
export SPRING_PROFILES_ACTIVE=dev
# A fresh random secret per run unless you set one. Access tokens from a previous run become invalid, which is fine for dev.
export JWT_SECRET="${JWT_SECRET:-$(openssl rand -base64 48)}"

if curl -s -o /dev/null "localhost:$PORT/actuator/health"; then
  echo "Port $PORT is already serving requests. Stop the other process first." >&2
  exit 1
fi

docker compose -f "$ROOT/docker-compose.yml" up -d db
cd "$ROOT/backend"
exec ./mvnw spring-boot:run
