#!/usr/bin/env bash
# Creates the shared lab cluster. Safe to re-run: it skips creation if the cluster exists.
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
NAME="${CLUSTER_NAME:-interview-labs}"
if kind get clusters 2>/dev/null | grep -qx "$NAME"; then
  echo "Cluster '$NAME' already exists."
else
  kind create cluster --name "$NAME" --config "$HERE/kind-config.yaml"
fi
kubectl config use-context "kind-$NAME"
kubectl get nodes -L topology.kubernetes.io/zone
