# Notes: AKS building blocks (UNVERIFIED commands: check `az ... --help`)

## Node pools
- A cluster has a **system pool** (runs CoreDNS, metrics-server, etc.) and any number of **user pools**.
- Taints, labels, VM size, zones, spot and autoscaler limits are set **per pool**, so they survive scale-out, upgrades and node replacement.
```bash
az aks nodepool add -g $RG --cluster-name $AKS -n gpupool \
  --node-count 1 --node-vm-size $VM_SIZE --mode User \
  --node-taints sku=gpu:NoSchedule --labels pool=gpu
az aks nodepool scale / update --enable-cluster-autoscaler --min-count 0 --max-count 3 ...
```
- Spot pools: `--priority Spot --eviction-policy Delete --spot-max-price -1`; AKS adds the taint `kubernetes.azure.com/scalesetpriority=spot:NoSchedule` automatically.

## Networking
Azure CNI Overlay (pods get overlay IPs, VNet IPs not exhausted), Azure CNI (pod IPs from the VNet), kubenet (legacy). Network policy engine (Azure NPM, Calico, Cilium) is chosen **at cluster creation**.

## Workload Identity
```
pod (label azure.workload.identity/use=true, serviceAccountName: wi-sa)
   SA annotated azure.workload.identity/client-id=<managed identity client id>
   -> mutating webhook injects AZURE_CLIENT_ID, AZURE_TENANT_ID, AZURE_FEDERATED_TOKEN_FILE and a projected token
   -> app exchanges the token with Entra ID
Entra ID: federated credential on the managed identity trusts issuer=<cluster OIDC issuer URL>, subject=system:serviceaccount:<ns>:<sa>
   -> issues an access token for the managed identity
Azure RBAC on the target (Key Vault Secrets User) decides what that identity may do
```
No client secret exists. Replaces the older Pod Identity (deprecated).

## Key Vault
Use `--enable-rbac-authorization true` and Azure roles (`Key Vault Secrets User` for reading, `Secrets Officer` for writing). RBAC changes can take a few minutes to propagate. Vault names are global and soft-delete keeps the name reserved for a while (`az keyvault purge`).

## KEDA add-on
`az aks update -g $RG -n $AKS --enable-keda` installs KEDA. A `ScaledObject` points at a Deployment and one or more triggers (cron, Prometheus, Service Bus, HTTP add-on...). KEDA creates and manages an HPA (min/max, scale to zero allowed with minReplicaCount 0).

## Cost levers
Free control-plane tier, right-size VMs, cluster autoscaler (scale to zero on user pools), spot pools for interruptible training, `az aks stop`, tags + budgets/alerts, delete the resource group when done.

## Handy
```bash
az aks get-credentials -g $RG -n $AKS --file ./.kubeconfig --overwrite-existing
az aks show -g $RG -n $AKS --query oidcIssuerProfile.issuerUrl -o tsv
az aks nodepool list -g $RG --cluster-name $AKS -o table
az group delete -n $RG --yes --no-wait
```
