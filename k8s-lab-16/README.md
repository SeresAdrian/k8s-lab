# Lab 16: AKS capstone (tainted GPU-style pool, Workload Identity, KEDA)

> **UNVERIFIED AND COSTS MONEY.** Unlike labs 01-15, nothing in this lab has been run: the `az` CLI is
> not installed on the machine where it was written and it creates real Azure resources. The commands
> follow Azure's documented flags as best I know them, but flags and defaults change. If a command
> errors, run `az <command> --help` and trust that over this text. Read the cost section first.

**Interview topic:** AKS node pools and taints, Workload Identity (no secrets), Key Vault, KEDA, cost control
**Book:** none (the book predates AKS). This lab applies labs 04, 09, 10 and 12 on Azure.
**Time:** 2-3 hours including waiting for Azure
**Namespace:** `lab16`

## Cost and safety (read before running anything)
- Billed resources: 2 small AKS nodes (a system pool and a user pool), a managed identity (free), a Key Vault (pennies), disks and public IPs. The AKS control plane is on the free tier here. **Check current prices for the VM size you choose; I have not quoted numbers because they vary by region.**
- Do the lab in one sitting and run `scripts/99-cleanup.sh` **the same day**. Deleting the resource group removes everything.
- Everything lives in **one resource group** (`rg-k8s-lab16-<suffix>`), so cleanup is a single delete.
- Don't use GPU VM sizes unless you have quota and want to pay for them; the lab uses an ordinary VM size **as a stand-in for the GPU pool**. The scheduling concepts are identical (taint + label + toleration + selector).
- Use a subscription you are allowed to spend in. Never put real secrets into the test Key Vault.

## Prerequisites
- Azure subscription and permission to create resource groups, AKS, managed identities, Key Vault and role assignments
- `az` CLI (`brew install azure-cli`), signed in: `az login`; correct subscription: `az account set --subscription <id>`
- `kubectl`, `python3`, `envsubst` (from `gettext`: `brew install gettext` on macOS)
- Check you can create AKS in your region and that the VM size has quota: `az vm list-skus --location <region> --size Standard_D2s --output table`

## How this lab is organised
`scripts/` holds numbered scripts that create things; **read each one before running it**. They are
deliberately small so you can see every `az` flag. Variables are in `scripts/00-env.sh`.
All scripts keep their kubeconfig in `./.kubeconfig` so they never change your normal `kubectl` context.

## Homework

### Task 1: Create the cluster
Read, then run: `scripts/01-create-cluster.sh`
1. Which flag turns on the OIDC issuer? Which turns on the Workload Identity webhook? Why do you need both?
2. What does `--network-plugin azure --network-plugin-mode overlay` choose, and how does it differ from kubenet and from classic Azure CNI (pod IPs from the VNet)? Write it in `my-answers.md`.
3. `export KUBECONFIG=$PWD/.kubeconfig; kubectl get nodes -o wide`. Which labels does AKS put on nodes (`agentpool`, `kubernetes.azure.com/*`)?

### Task 2: A tainted "GPU-style" node pool (applies lab 04)
Run `scripts/02-gpu-style-pool.sh`, then deploy `starter/workloads.yaml` (a `web` Deployment and an `inference` Deployment).
1. Where do the `web` pods land? Where do the `inference` pods land? (`kubectl get pods -n lab16 -o wide`)
2. `inference` is Pending or on the wrong pool. Finish `starter/workloads.yaml` (toleration + nodeSelector for `pool=gpu`) so that **only** `inference` runs on the `gpupool` nodes and `web` never does.
3. Why does AKS set the taint **on the node pool** (`--node-taints`) rather than you tainting nodes with `kubectl`? (Think: scale-out, upgrades, node replacement.)
4. What would you change for a real GPU pool? (GPU VM size, NVIDIA device plugin / GPU Operator, `nvidia.com/gpu` limits, MIG, spot pool with its own taint.)

### Task 3: Workload Identity: read a Key Vault secret with no secret (applies lab 10 and 12)
Read, then run `scripts/03-workload-identity.sh`. It creates a managed identity, a federated credential, a Key Vault with RBAC, one test secret, and renders `starter/wi-pod.yaml` from the template.
1. `kubectl apply -f .rendered/wi-pod.yaml` and read the pod logs. It does **not** work. (Troubleshooting.) Find out why. The pod prints a diagnostic when the webhook did not inject the token file.
2. There are **two** bugs in the starter templates: a missing pod label and a missing ServiceAccount annotation. Fix them (see `HINTS.md` if stuck) and confirm the pod prints the secret value.
3. Draw (in `my-answers.md`, ASCII is fine) the chain: pod -> projected ServiceAccount token (audience `api://AzureADTokenExchange`) -> Entra ID checks the federated credential (issuer + subject) -> access token for the managed identity -> Key Vault checks Azure RBAC (`Key Vault Secrets User`) -> secret.
4. Why is there no secret anywhere in the cluster or in the pod spec? What would you rotate if a node were compromised?

### Task 4: KEDA (applies lab 09)
Run `scripts/04-keda.sh` (enables the AKS KEDA add-on and renders a cron-based `ScaledObject` for `web`).
1. Watch `kubectl get scaledobject,hpa,deploy -n lab16`. KEDA creates an HPA for you. What replica count do you see in the cron window, and what after it ends?
2. Explain how KEDA differs from a plain HPA (external scalers, scale from/to zero, it feeds the HPA through the external metrics API).
3. For an LLM inference service, which trigger would you use instead of cron? (queue length, Prometheus query on in-flight requests, HTTP concurrency.)

### Task 5: Cost and cleanup (do not skip)
1. Run `scripts/99-cleanup.sh`.
2. Confirm: `az group exists --name <your RG>` prints `false` (it may take minutes).
3. Write down three other ways to keep an AKS bill small (stop the cluster with `az aks stop`, spot pools for training, autoscaler scale-down, right-sizing, free control-plane tier, tags and budgets).

### Task 6: The 5-minute interview narrative (my-answers.md)
Write the answer to: "Walk me through how you would give an AI platform team a secure, cost-controlled AKS cluster with GPU nodes." Use what you built: node pool design (taints, labels, spot), identity (Workload Identity, no secrets), scaling (KEDA + node autoscaling), network policy engine, Pod Security, cost controls.

## Done when
```bash
./verify.sh            # needs the cluster from Task 1-4 to still exist; run it BEFORE cleanup
```
Then run `scripts/99-cleanup.sh` and tick Task 5.

## Interview questions to rehearse aloud
- Why is Workload Identity better than putting a client secret in a Kubernetes Secret?
- What is a federated credential, and what are the issuer and subject?
- How do you keep non-GPU workloads off GPU nodes on AKS? Where is the taint configured and why there?
- AKS cluster autoscaler vs KEDA vs HPA: who scales what?
- What is the OIDC issuer for?
