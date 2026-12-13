#!/usr/bin/env bash
# Start the local dev stack: Postgres (docker compose) and the Spring Boot backend on port 8081.
# Sets its own JAVA_HOME, PORT, and profile so the result does not depend on your shell environment.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
# Java 21: WSL keeps it in ~/tools; on Windows, Android Studio's bundled JBR is used (see ADR-0008).
if [ -z "${JAVA_HOME:-}" ]; then
  for jdk in "$HOME/tools/jdk-21.0.13.1+2" "/c/Program Files/Android/Android Studio1/jbr"; do
    if [ -d "$jdk" ]; then export JAVA_HOME="$jdk"; break; fi
  done
fi
export PATH="$JAVA_HOME/bin:$PATH"
# Docker Desktop's CLI is not on PATH in shells opened before it was installed.
if ! command -v docker >/dev/null && [ -d "/c/Program Files/Docker/Docker/resources/bin" ]; then
  export PATH="/c/Program Files/Docker/Docker/resources/bin:$PATH"
fi
export PORT=8081
export SPRING_PROFILES_ACTIVE=dev
# A fresh random secret per run unless you set one. Access tokens from a previous run become invalid, which is fine for dev.
export JWT_SECRET="${JWT_SECRET:-$(openssl rand -base64 48)}"
# Local secrets such as TMDB_API_TOKEN live in the gitignored .env (see .env.example). Empty entries are skipped,
# so a copied template with "PORT=" does not override the values above.
if [ -f "$ROOT/.env" ]; then
  while IFS="=" read -r key value || [ -n "$key" ]; do
    case "$key" in "" | "#"*) continue ;; esac
    if [ -n "$value" ]; then export "$key=$value"; fi
  done < <(tr -d '\r' < "$ROOT/.env")
fi

if curl -s -o /dev/null "localhost:$PORT/actuator/health"; then
  echo "Port $PORT is already serving requests. Stop the other process first." >&2
  exit 1
fi

docker compose -f "$ROOT/docker-compose.yml" up -d db
cd "$ROOT/backend"
exec ./mvnw spring-boot:run
