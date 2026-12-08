#!/usr/bin/env bash
# UNVERIFIED. Deletes EVERYTHING this lab created (the whole resource group). Run it the same day.
set -euo pipefail
source "$(dirname "$0")/00-env.sh"
az group show --name "$RG" --query "{name:name,location:location}" -o table
read -r -p "Delete resource group $RG and everything in it? [y/N] " ans; [ "$ans" = y ] || exit 1
az group delete --name "$RG" --yes --no-wait
echo "Deletion started (runs in the background). Check:  az group exists --name $RG"
echo "The Key Vault stays soft-deleted for a while; purge it if you want the name back:  az keyvault purge --name $KV"
rm -f "$LAB_DIR/.kubeconfig"
