#!/usr/bin/bash
set -euo pipefail

kubectl port-forward svc/pipeline-app 8080:8080 > /dev/null &
PF_PID=$!
trap 'kill $PF_PID' EXIT

for i in {1..10}; do
    if curl -sf localhost:8080/healthz > /dev/null; then
        break
    fi
    sleep 1
done

echo "Checking /healthz..."
curl -sf localhost:8080/healthz

echo
echo "Checking /version..."
curl -sf localhost:8080/version
echo