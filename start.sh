#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p nginx/local-certs
if [[ ! -e nginx/local-certs/server.crt && ! -e nginx/local-certs/server.key ]]; then
    (umask 077
     openssl req -x509 -newkey rsa:2048 -nodes -days 365 -subj /CN=localhost \
        -addext "subjectAltName=DNS:localhost,IP:127.0.0.1" \
        -keyout nginx/local-certs/server.key -out nginx/local-certs/server.crt)
fi
docker compose up -d --build
echo "Swagger: https://localhost/swagger"
