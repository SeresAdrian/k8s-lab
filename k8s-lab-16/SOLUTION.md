# Solution (model answers; the commands are unverified)

## Task 1
- `--enable-oidc-issuer` publishes the cluster's service-account signing keys at a public issuer URL so Entra ID can validate tokens; `--enable-workload-identity` installs the webhook that injects the token. You need both.
- CNI Overlay: pods get IPs from a private overlay range (not the VNet), so you don't exhaust VNet addresses; node-to-pod traffic is routed by the dataplane. kubenet: older routing-table approach with limits; classic Azure CNI: each pod gets a VNet IP (best direct reachability, uses lots of IPs).

## Task 2
`web` lands on the system/default pool; `inference` lands only on `gpupool` once it tolerates `sku=gpu:NoSchedule` and selects `pool=gpu` (`solution/workloads.yaml`). The taint is set at pool level so every node the pool ever creates (scale-out, upgrade surge, replacement) has it, whereas a `kubectl taint` on one node is lost when the node is replaced. A real GPU pool adds a GPU VM size, the NVIDIA device plugin or GPU Operator, `limits: nvidia.com/gpu`, optional MIG/time-slicing, and a separate spot pool with its own taint and a lower PriorityClass for training.

## Task 3
Bugs: pod label `azure.workload.identity/use: "true"` missing, and ServiceAccount annotation `azure.workload.identity/client-id` missing. Fixed templates: `solution/wi-pod.yaml.tpl`.
Chain: projected SA token (audience `api://AzureADTokenExchange`) -> Entra ID validates signature via the OIDC issuer and matches issuer+subject to the federated credential -> access token for the managed identity -> Key Vault evaluates Azure RBAC (`Key Vault Secrets User`) -> secret value.
No secret exists in the cluster or manifest: only a client **id** (not secret) and a short-lived token. If a node is compromised the attacker can only obtain tokens for identities of pods on that node, scoped by the federated credential subject and expiring quickly; remove the federated credential / role assignment to revoke, nothing to rotate.

## Task 4
Inside the cron window KEDA scales `web` to the desired count (3); after the window it returns to `minReplicaCount`. KEDA creates an HPA (named `keda-hpa-<scaledobject>`) and feeds it external metrics, supports many scalers and scale-to/from-zero, which a plain HPA (CPU/memory/custom metrics) can't do natively. For inference: queue length (Service Bus/Kafka), Prometheus in-flight requests per replica, or HTTP concurrency (KEDA HTTP add-on).

## Task 5
`az group delete` removes the AKS cluster, node resource group, identity, vault (soft-deleted; purge it if you want the name back). Other levers: `az aks stop`, spot pools for interruptible training, cluster autoscaler with `min-count 0` on user pools, right-size VMs, budgets/alerts, tags, free control-plane tier for non-prod.

## Task 6 (outline of a strong answer)
Pools: small system pool; CPU user pool; GPU on-demand pool for inference (tainted `sku=gpu`, labelled); GPU spot pool for training (spot taint, lower priority, checkpointing). Identity: Entra ID + RBAC for people, Workload Identity for pods, Key Vault via CSI where files are needed, no stored secrets. Scaling: KEDA on queue/concurrency, cluster autoscaler or node auto-provisioning, over-provisioning for GPU node warm-up, PDBs. Network: policy engine chosen at creation, default-deny per namespace with DNS allow. Pod security: PSA `restricted`, Azure Policy. Cost: quotas per team (including `nvidia.com/gpu`), autoscaler scale-down, spot, budgets and alerts, resource group cleanup for experiments.
