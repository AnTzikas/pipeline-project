#!/usr/bin/env bash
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

go run scripts/loadtest.go -url http://localhost:8080/work -n 10000 -c 50 -p95-ms 200