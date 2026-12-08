# Solution

## Task 2
The mounted file updates after the kubelet's next sync (typically within about a minute, can take up to ~2). The env var stays at the old value until the container restarts. Your app must re-read the file on change (watch it, or poll). For a bare pod: delete and re-create it; for a Deployment: `kubectl rollout restart` (or change a checksum annotation).

## Task 3
Base64 decoding gives the clear text: anyone with `get secret` can read it. Prefer files (tmpfs, tighter permissions, no `/proc/<pid>/environ` leakage) over env vars. On AKS etcd is encrypted at rest by the platform, but RBAC `get secrets` still reveals values: restrict it, and prefer Key Vault via CSI.

## Task 4
`CreateContainerConfigError`: the kubelet can't build the container config because a referenced ConfigMap/Secret/key is missing (image pulling hasn't even been attempted). `ImagePullBackOff` = can't fetch the image; `CrashLoopBackOff` = the process starts and exits.
Causes: wrong key name `LOGLEVEL` (should be `LOG_LEVEL`), and Secret `db-creds` didn't exist. Fixed file: `solution/pod-broken-fixed.yaml`; create the Secret with `solution/secret.sh`.

## Task 5
Update is rejected (`field is immutable`). Benefits: no accidental edits, kubelet stops watching it (less API load). Change = new object name + roll the workload.

## Task 6 (model answer)
Workload Identity gives the pod an Entra identity without secrets. Mount Key Vault secrets with the Secrets Store CSI driver (files, optional sync to K8s Secret and env) or use External Secrets Operator to sync. Trade-offs: CSI = no secret at rest in etcd if you don't sync, needs the driver and a restart/rotation story; ESO = native Secrets (usable everywhere) but they live in etcd; plain K8s Secrets = simplest, weakest. Better still: use Entra auth directly (no password at all, e.g. managed identity to Azure OpenAI or PostgreSQL).
