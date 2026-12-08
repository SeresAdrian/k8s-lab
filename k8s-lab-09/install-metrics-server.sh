#!/usr/bin/env bash
# Installs metrics-server (needed for `kubectl top` and CPU/memory HPA) and makes it work on kind.
# kind's kubelets use self-signed certificates, so we add --kubelet-insecure-tls. NEVER do that in production.
set -euo pipefail
URL="https://github.com/kubernetes-sigs/metrics-server/releases/latest/download/components.yaml"
kubectl apply -f "$URL"
if ! kubectl -n kube-system get deploy metrics-server -o jsonpath='{.spec.template.spec.containers[0].args}' | grep -q kubelet-insecure-tls; then
  kubectl -n kube-system patch deploy metrics-server --type=json \
    -p '[{"op":"add","path":"/spec/template/spec/containers/0/args/-","value":"--kubelet-insecure-tls"}]'
fi
kubectl -n kube-system rollout status deploy/metrics-server --timeout=120s
echo "Waiting for the metrics API (can take ~60s)..."
for i in $(seq 1 30); do kubectl top nodes >/dev/null 2>&1 && break; sleep 4; done
kubectl top nodes
