# Solution

## Task 1
403 Forbidden: you *are* authenticated (the API server knows the SA), you aren't authorised. The body says `User "system:serviceaccount:lab10:reader" cannot list resource "pods" in API group "" in the namespace "lab10"`. 401 would mean the token was rejected.

## Task 2
Two bugs: Role has verbs `["get"]` only (needs `list`; add `watch` for controllers), and the RoleBinding subject is `readr` (typo). Fixed file: `solution/rbac-fixed.yaml`.

## Task 3
| Question | Answer |
|---|---|
| list pods in lab10 | yes |
| delete pods in lab10 | no |
| list pods in kube-system | no (Role is namespaced) |
| get secrets in lab10 | no |
`can-i --list` shows the pod verbs plus some default `selfsubjectaccessreviews` and discovery rules.

## Task 4
`solution/clusterrole.yaml`. A ClusterRole bound with a RoleBinding gives namespaced access using a shared role definition (that's how the built-in `view`, `edit`, `admin` roles are used).

## Task 5
`solution/no-token-pod.yaml`. Most app pods never call the API server; a stolen token from a compromised pod would otherwise be a foothold.

## Task 6
`cluster-admin` is bound to `system:masters` (and in kind the admin user). The `default` ServiceAccount can do almost nothing (only discovery/self-review), which is why you create a dedicated SA per workload.

## Task 7 (model answer)
People sign in through Entra ID; AKS maps their identity/groups to Kubernetes RBAC (or evaluates Azure RBAC roles directly). Pods use Workload Identity: the pod's projected ServiceAccount token (audience `api://AzureADTokenExchange`) is exchanged by Entra ID for an access token for a managed identity because a federated credential trusts that issuer+subject. No long-lived secret exists to leak, rotate or commit.
