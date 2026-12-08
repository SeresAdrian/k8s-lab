#!/usr/bin/env bash
# UNVERIFIED. Adds a user node pool that stands in for a GPU pool: tainted and labelled. COSTS MONEY (one more VM).
set -euo pipefail
source "$(dirname "$0")/00-env.sh"
az aks nodepool add \
  --resource-group "$RG" --cluster-name "$AKS" --name gpupool \
  --mode User --node-count 1 --node-vm-size "$VM_SIZE" \
  --node-taints "sku=gpu:NoSchedule" --labels pool=gpu
kubectl get nodes -L agentpool,pool
kubectl get nodes -o custom-columns=NAME:.metadata.name,TAINTS:.spec.taints
kubectl create namespace "$K8S_NS" --dry-run=client -o yaml | kubectl apply -f -
echo "Now finish starter/workloads.yaml and apply it:  kubectl apply -f starter/workloads.yaml"
