# pipeline-project

![CI](https://github.com/AnTzikas/pipeline-project/actions/workflows/ci.yaml/badge.svg)

Small learning project: a trivial Go HTTP service used as a vehicle to build a real
CI/CD pipeline — Docker, Helm, and Kubernetes (via `kind`), fully automated in
GitHub Actions. The point of the project is the pipeline, not the app.

## Architecture

```
Go HTTP service (stdlib only)
  -> multi-stage Dockerfile (golang:1.22 builder -> distroless/static:nonroot runtime, ~9MB image)
  -> Helm chart (charts/pipeline-app)
  -> kind cluster, 1 control-plane + 2 workers (kind/cluster.yaml)
  -> GitHub Actions: lint/test -> build & push to GHCR -> deploy to kind & verify
```

The app exposes `/healthz`, `/version` (git SHA, injected at build time via
`-ldflags -X main.version=...`), `/work` (benchmark target, atomic counter),
`/metrics` (hand-rolled Prometheus text format).

## Running it locally

```bash
# build the image
docker build --build-arg VERSION=local -t pipeline-app:dev .

# create the cluster and load the image into it
kind create cluster --name pipeline --config kind/cluster.yaml
kind load docker-image pipeline-app:dev --name pipeline

# deploy
helm install pipeline-app charts/pipeline-app

# check it
kubectl get pods -o wide
kubectl port-forward svc/pipeline-app 8080:8080
curl localhost:8080/healthz
```

Tear down with `kind delete cluster --name pipeline` when done — the cluster is
disposable by design; nothing of value lives in it.

## CI pipeline (`.github/workflows/ci.yaml`)

Three sequential jobs, every push:

1. **lint-and-test** — `go vet`, `go test -race`, `helm lint`.
2. **build-and-push** — multi-stage Docker build, tagged with the commit SHA, pushed to GHCR.
3. **deploy-and-verify** — spins up a fresh 3-node `kind` cluster on the runner, pulls the
   exact image just pushed (not a rebuild), `helm install`s it, waits for rollout, then runs
   `scripts/smoke-test.sh` and `scripts/load-test.sh` against it.

## Load test

`scripts/loadtest.go` is a small worker-pool HTTP load generator (no external deps). A real
run against the local 3-node cluster, 10k requests / 50 concurrent:

```
p50=2.0ms  p95=3.0ms  p99=4.0ms  throughput=9122 req/s  0 errors
```

Fails the CI job (non-zero exit) if any request errors or p95 exceeds the configured
threshold (`-p95-ms`, default 200ms).


## AWS Platform (in progress)

Building this app's CI/CD foundation out into a full production-grade platform
on AWS, entirely as code:

- **Terraform** — VPC, subnets, EC2 (multi-AZ), S3 remote state, DNS
- **Ansible** — Linux hardening + k3s cluster bootstrap (idempotent roles)
- **ArgoCD** — GitOps delivery (app-of-apps, drift auto-correction)
- **Prometheus / Grafana / Loki** — metrics, logs, SLOs, paging alerts
- **CloudNativePG** — Postgres with S3 backups and tested point-in-time restore
- **Chaos testing** — failure injection with measured MTTR per failure mode

Runs on the AWS Free Plan (~€0). Rebuildable from zero with `make up`.
See `docs/decisions/` for architecture decision records.