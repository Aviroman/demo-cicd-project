#!/bin/bash

set -e

echo "Checking application health"

curl --fail --retry 5 --retry-connrefused \
    --retry-delay 2 --max-time 5 \
    http://localhost:5000/health

echo "Application is healthy"
