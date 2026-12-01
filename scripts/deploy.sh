#!/bin/bash

set -e

cd "$(dirname "$0")/.."

echo "Building Docker image"
docker build -t demo-app:latest .

echo "Testing Docker image"
docker run --rm demo-app:latest python -m pytest -v

echo "Removing old container"
docker rm -f demo-app || true

echo "Starting new container"
docker run -d \
    --name demo-app \
    --restart unless-stopped \
    -p 5000:5000 \
    demo-app:latest

echo "Validating application"
bash scripts/validate.sh

echo "Deployment completed successfully"
