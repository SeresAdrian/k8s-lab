#!/usr/bin/env bash
# UNVERIFIED. Creates a resource group and a small AKS cluster. THIS COSTS MONEY until you run 99-cleanup.sh.
set -euo pipefail
source "$(dirname "$0")/00-env.sh"
command -v az >/dev/null || { echo "az CLI not found: brew install azure-cli"; exit 1; }
az account show --query "{name:name,id:id}" -o table
read -r -p "Create resources in the subscription above (costs money)? [y/N] " ans; [ "$ans" = y ] || exit 1

az group create --name "$RG" --location "$LOCATION" --tags purpose=k8s-lab16 --output none

# System pool of 1 small node; OIDC issuer + workload identity enable Workload Identity (task 3).
az aks create \
  --resource-group "$RG" --name "$AKS" \
  --tier free \
  --node-count 1 --node-vm-size "$VM_SIZE" --nodepool-name systempool \
  --network-plugin azure --network-plugin-mode overlay \
  --enable-oidc-issuer --enable-workload-identity \
  --generate-ssh-keys

az aks get-credentials --resource-group "$RG" --name "$AKS" --file "$KUBECONFIG" --overwrite-existing
kubectl get nodes -o wide --show-labels | head -5
echo "Cluster ready. Use it with:  export KUBECONFIG=$KUBECONFIG"
