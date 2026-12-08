# Notes: RBAC

## Request path
`client -> authenticate (who are you?) -> authorize (RBAC: may you?) -> admission -> etcd`
- 401 = authentication failed. 403 = authenticated but not authorised.

## Subjects
Users and groups (from your identity provider; Kubernetes has no User objects) and **ServiceAccounts** (namespaced objects; identity of pods: `system:serviceaccount:<ns>:<name>`).

## Objects
| Object | Scope | Meaning |
|---|---|---|
| Role | namespace | verbs on resources in that namespace |
| ClusterRole | cluster | same, but also cluster-scoped resources (nodes, namespaces, PVs) or reusable across namespaces |
| RoleBinding | namespace | grants a Role *or ClusterRole* to subjects inside one namespace |
| ClusterRoleBinding | cluster | grants a ClusterRole everywhere |

RBAC is **additive only** (no deny rules). Default is deny.

## Role skeleton
```yaml
rules:
  - apiGroups: [""]          # "" = core group (pods, services, secrets...)
    resources: ["pods"]
    verbs: ["get", "list", "watch"]
```
`list` and `get` are different verbs (a common bug): `kubectl get pods` needs `list`.

## Debug
```bash
kubectl auth can-i list pods -n lab10 --as=system:serviceaccount:lab10:reader
kubectl auth can-i --list -n lab10 --as=system:serviceaccount:lab10:reader
kubectl describe rolebinding <name>        # check subject kind/name/namespace
kubectl get role,rolebinding -n lab10
```
Binding mistakes to look for: wrong subject name, missing/wrong subject `namespace` (for ServiceAccounts), wrong `roleRef`, verb missing, resource misspelled.

## Tokens
Pods get a short-lived, auto-rotated, audience-bound token (projected volume) at `/var/run/secrets/kubernetes.io/serviceaccount/token`. Disable with `automountServiceAccountToken: false` when not needed.

## AKS
- People: Entra ID + Kubernetes RBAC, or **Azure RBAC for Kubernetes authorization**.
- Pods -> Azure: **Workload Identity** (OIDC issuer + federated credential on a managed identity + annotated ServiceAccount), no secrets.
