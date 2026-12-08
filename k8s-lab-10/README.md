# Lab 10: RBAC and ServiceAccounts

**Interview topic:** authentication vs authorization, ServiceAccount tokens, Role/RoleBinding/ClusterRole, least privilege, `kubectl auth can-i`
**Book:** ch. 12 "Securing the Kubernetes API server" (printed pp. 346-373)
**Time:** 60 minutes
**Namespace:** `lab10`

## Why this matters
Every security round asks about least privilege. You will watch a pod get a 403 from the API
server, then grant exactly the access it needs, and debug a broken Role/RoleBinding.

## Setup
```bash
kubectl create namespace lab10
kubectl apply -f starter/sa-and-pod.yaml
kubectl wait --for=condition=Ready pod/api-client -n lab10 --timeout=60s
```
Helper to call the API **from inside the pod** with its ServiceAccount token. Paste this shell function into your terminal (tested in zsh):
```bash
podapi(){ kubectl exec -n lab10 api-client -- sh -c "curl -s -w ' [HTTP %{http_code}]\n' --cacert /var/run/secrets/kubernetes.io/serviceaccount/ca.crt -H \"Authorization: Bearer \$(cat /var/run/secrets/kubernetes.io/serviceaccount/token)\" https://kubernetes.default.svc$1"; }
```
Usage: `podapi /api/v1/namespaces/lab10/pods`

## Homework

### Task 1: The 403
1. Call `GET /api/v1/namespaces/lab10/pods` from the pod. Result?
2. Read the JSON body: it names the user (`system:serviceaccount:lab10:reader`), the verb, the resource and the namespace. Which of these two things happened: *authentication failed* or *authorization failed*? How do you tell (401 vs 403)?

### Task 2: Grant read access (troubleshooting)
`kubectl apply -f starter/rbac-broken.yaml` creates a Role and RoleBinding that are meant to let `reader` list pods in `lab10`. The call still fails. There are **two** bugs.
1. Use the API server's own opinion, not guessing:
   `kubectl auth can-i list pods -n lab10 --as=system:serviceaccount:lab10:reader`
2. Inspect: `kubectl describe role pod-reader -n lab10` and `kubectl describe rolebinding reader-binding -n lab10`.
3. Fix both bugs. Confirm `can-i` says `yes` and the pod gets `200`.

### Task 3: Prove it's *least* privilege
Using `kubectl auth can-i ... --as=system:serviceaccount:lab10:reader`, fill in the table in `my-answers.md`:
| Question | Expected |
|---|---|
| list pods in lab10 | yes |
| delete pods in lab10 | ? |
| list pods in kube-system | ? |
| get secrets in lab10 | ? |
| `can-i --list` shows what? | |

### Task 4: Cluster-wide access
1. Nodes are cluster-scoped, so a `Role` can't grant them. Create a **ClusterRole** `node-viewer` (get, list, watch on `nodes`) and a **ClusterRoleBinding** `reader-nodes` for the ServiceAccount.
2. From the pod, `GET /api/v1/nodes` should now return 200.
3. Answer: what does it mean when a **ClusterRole is bound with a RoleBinding**? (Namespaced grant using a reusable role definition. Try binding the built-in `view` ClusterRole in `lab10`.)

### Task 5: Don't give pods tokens they don't need
Create a pod `no-token` with `automountServiceAccountToken: false`. Prove that `/var/run/secrets/kubernetes.io/serviceaccount` doesn't exist inside it. Why is this a good default for most application pods?

### Task 6: Audit
1. Who has `cluster-admin`? `kubectl get clusterrolebindings -o wide | grep cluster-admin`
2. What can the `default` ServiceAccount in `lab10` do? (Answer with `can-i --list`.)

### Task 7: Azure mapping (my-answers.md)
Explain in your own words how a *person* and how a *pod* get authenticated and authorised on AKS:
Entra ID integration + Kubernetes RBAC or Azure RBAC for Kubernetes (people); **Workload Identity** with federated credentials (pods calling Azure services). Why is this better than putting a secret in an environment variable?

## Done when
```bash
./verify.sh
```

## Cleanup
```bash
kubectl delete namespace lab10
kubectl delete clusterrole node-viewer
kubectl delete clusterrolebinding reader-nodes
```

## Interview questions to rehearse aloud
- Authentication vs authorization in Kubernetes; where does each happen?
- Role vs ClusterRole; RoleBinding vs ClusterRoleBinding?
- A pod gets `403 Forbidden ... cannot list resource "pods"`. What do you do?
- Why shouldn't every pod have an API token mounted?
- How do pods on AKS call Azure Key Vault without secrets?
