# Lab 12: ConfigMaps and Secrets

**Interview topic:** env vs mounted config, live updates, Secrets are not encrypted, `CreateContainerConfigError`, Key Vault on AKS
**Book:** ch. 7 "ConfigMaps and Secrets" (printed pp. 191-224)
**Time:** 45 minutes
**Namespace:** `lab12`

## Why this matters
Easy points if you know the pitfalls: environment variables don't update, mounted files do (eventually),
base64 is not encryption, and a missing key blocks a pod from even starting.

## Setup
```bash
kubectl create namespace lab12
kubectl apply -f starter/configmap.yaml -f starter/pod-config.yaml
kubectl logs -n lab12 cfg -f        # prints env + file every 10s
```

## Homework

### Task 1: Read the config two ways
In the `cfg` pod, `LOG_LEVEL` comes from the ConfigMap **as an env var** and `app.properties` as a **mounted file** (`/etc/app/app.properties`). Confirm both in the logs.

### Task 2: Update the ConfigMap, who notices?
1. Edit the ConfigMap: `LOG_LEVEL: debug` and change `app.properties` (for example `feature.x=on`).
   `kubectl apply -f` your edited copy, or `kubectl edit configmap app-config -n lab12`.
2. Watch the pod's logs. Record: how long until the **file** changes? Does the **env var** ever change without a restart?
3. Why the difference? (Env vars are fixed at container start; mounted ConfigMaps are refreshed by the kubelet on its sync period.) How would your *application* have to behave to pick up file changes?
4. Make the env var update: `kubectl rollout restart` works for Deployments. What do you do for a bare pod?

### Task 3: Secrets are base64, not encryption
1. Create a Secret `db-creds` with `username=app` and `password=s3cr3t-lab` (an obviously fake value).
2. Read it back as a user with `get secret` permission: `kubectl get secret db-creds -n lab12 -o jsonpath='{.data.password}' | base64 -d`.
3. Mount it into a pod as files **and** consume it as an env var (see `solution/pod-secret.yaml` after trying). Which is safer and why? (Env vars leak via `/proc`, crash dumps, `kubectl describe`-adjacent tooling, and child processes.)
4. Is etcd encrypting it? What would you check? (On AKS: encryption at rest of etcd is on by default with platform keys; many teams use Key Vault + CSI driver instead of storing secrets in the cluster.)

### Task 4: The pod that won't start (troubleshooting)
```bash
kubectl apply -f starter/pod-broken.yaml
kubectl get pod broken-cfg -n lab12
```
1. STATUS is `CreateContainerConfigError`. What is that and how does it differ from `ImagePullBackOff` and `CrashLoopBackOff`?
2. Find **both** causes with `kubectl describe pod broken-cfg -n lab12` (look at Events; it reports one at a time as you fix them).
3. Fix them (do not edit the ConfigMap key names; fix the pod spec and create whatever is missing).

### Task 5: Immutability
Create a ConfigMap `frozen` with `immutable: true`. Try to change a value. What happens, why would you want it (performance and accidental-change safety), and how do you "change" it?

### Task 6: Design (my-answers.md)
How would you deliver an Azure OpenAI key or a database password to a pod on AKS **without** a Kubernetes Secret? Name the components (Workload Identity, Key Vault, Secrets Store CSI driver / External Secrets) and the trade-offs of each.

## Done when
```bash
./verify.sh
```

## Cleanup
```bash
kubectl delete namespace lab12
```

## Interview questions to rehearse aloud
- Env var vs mounted ConfigMap: what updates and what doesn't?
- Are Kubernetes Secrets secure? What would you improve?
- What does `CreateContainerConfigError` mean?
- What is `subPath` and why do subPath mounts not receive updates?
