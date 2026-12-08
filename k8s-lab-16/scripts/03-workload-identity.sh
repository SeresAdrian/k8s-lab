#!/usr/bin/env bash
# UNVERIFIED. Creates a managed identity, federated credential, Key Vault (RBAC), one test secret,
# and renders the pod/service-account manifests into .rendered/. Nothing here handles a real secret.
set -euo pipefail
source "$(dirname "$0")/00-env.sh"
command -v envsubst >/dev/null || { echo "envsubst not found: brew install gettext"; exit 1; }

OIDC_ISSUER="$(az aks show -g "$RG" -n "$AKS" --query oidcIssuerProfile.issuerUrl -o tsv)"
echo "OIDC issuer: $OIDC_ISSUER"

az identity create --name "$IDENTITY" --resource-group "$RG" --location "$LOCATION" --output none
export CLIENT_ID="$(az identity show -g "$RG" -n "$IDENTITY" --query clientId -o tsv)"
PRINCIPAL_ID="$(az identity show -g "$RG" -n "$IDENTITY" --query principalId -o tsv)"
export TENANT_ID="$(az account show --query tenantId -o tsv)"

# The federated credential says: tokens from THIS issuer for THIS service account may act as THIS identity.
az identity federated-credential create \
  --name lab16-fed --identity-name "$IDENTITY" --resource-group "$RG" \
  --issuer "$OIDC_ISSUER" --subject "system:serviceaccount:${K8S_NS}:${SA_NAME}"

az keyvault create --name "$KV" --resource-group "$RG" --location "$LOCATION" --enable-rbac-authorization true --output none
KV_ID="$(az keyvault show -n "$KV" -g "$RG" --query id -o tsv)"

# You need rights to write the test secret; the identity only needs to READ it.
ME="$(az ad signed-in-user show --query id -o tsv)"
az role assignment create --role "Key Vault Secrets Officer" --assignee-object-id "$ME" --assignee-principal-type User --scope "$KV_ID" --output none
az role assignment create --role "Key Vault Secrets User" --assignee-object-id "$PRINCIPAL_ID" --assignee-principal-type ServicePrincipal --scope "$KV_ID" --output none
echo "Waiting for role assignment to propagate (can take a few minutes)..."
for i in $(seq 1 20); do
  az keyvault secret set --vault-name "$KV" --name "$SECRET_NAME" --value "$SECRET_VALUE" --output none 2>/dev/null && break
  sleep 15
done

export KV SECRET_NAME K8S_NS SA_NAME
# Render the STARTER templates (they contain bugs on purpose). Fixed versions are in solution/.
for f in starter/wi-pod.yaml.tpl; do
  envsubst '${CLIENT_ID} ${TENANT_ID} ${KV} ${SECRET_NAME} ${K8S_NS} ${SA_NAME}' < "$LAB_DIR/$f" > "$LAB_DIR/.rendered/$(basename "${f%.tpl}")"
done
echo "Rendered .rendered/wi-pod.yaml. Apply it:  kubectl apply -f .rendered/wi-pod.yaml  then:  kubectl logs -n $K8S_NS wi-test"
