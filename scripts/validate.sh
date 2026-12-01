#!/bin/bash
set -e

echo "Waiting for application to start..."

for i in {1..15}
do
    if curl -fsS --max-time 5 http://127.0.0.1:5000/health
    then
        echo ""
        echo "Application health check successful"
        exit 0
    fi

    echo "Attempt $i failed. Retrying..."
    sleep 3
done

echo "Application health check failed"
docker logs --tail 50 demo-app
exit 1
