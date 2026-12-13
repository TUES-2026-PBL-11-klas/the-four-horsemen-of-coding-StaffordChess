#!/usr/bin/env bash
# Opens local tunnels to the cluster's ArgoCD and observability UIs.
# Press Ctrl+C to close all of them.
set -euo pipefail

CONTEXT="${KUBE_CONTEXT:-stafford-chess-cluster}"

echo "Switching kubectl context to ${CONTEXT}..."
kubectl config use-context "$CONTEXT"

echo "ArgoCD initial admin password:"
kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" | base64 -d
echo

# Stop every background port-forward when the script exits.
trap 'kill $(jobs -p) 2>/dev/null || true' EXIT

kubectl port-forward -n argocd        svc/argocd-server 8080:443  &
kubectl port-forward -n observability svc/prometheus    9090:9090 &
kubectl port-forward -n observability svc/grafana       3000:3000 &
kubectl port-forward -n observability svc/loki          3100:3100 &

cat <<INFO

  ArgoCD      https://localhost:8080   (user: admin)
  Prometheus  http://localhost:9090
  Grafana     http://localhost:3000
  Loki        http://localhost:3100

INFO

wait
