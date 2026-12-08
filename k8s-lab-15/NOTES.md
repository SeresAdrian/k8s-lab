# Notes: network and pod security

## NetworkPolicy basics
- Default: **all pods can talk to all pods**. A pod becomes isolated for a direction the moment **any** policy selects it for that direction (`policyTypes`).
- Policies are **additive allow-lists** (no deny rules). The union of all policies selecting a pod is what's allowed.
- `podSelector: {}` selects every pod in the namespace. An empty `ingress: []`/no ingress rules + `policyTypes: [Ingress]` = deny all ingress.
- Enforcement is done by the **CNI / network policy engine**, not the API server. If the engine doesn't support it, policies are silently ignored (a classic pitfall).
- Return traffic of allowed connections is allowed automatically (stateful).

## Rule shapes
```yaml
ingress:
  - from:
      - podSelector:       {matchLabels: {role: frontend}}      # same namespace
      - namespaceSelector: {matchLabels: {team: a}}             # separate list item = OR
    ports: [{protocol: TCP, port: 80}]
  - from:
      - namespaceSelector: {matchLabels: {kubernetes.io/metadata.name: x}}
        podSelector:       {matchLabels: {app: y}}              # same item = AND
  - from:
      - ipBlock: {cidr: 10.0.0.0/8, except: [10.1.0.0/16]}
```

## Egress and DNS
Denying egress also blocks DNS (port 53 to kube-dns). Always add:
```yaml
egress:
  - to:
      - namespaceSelector: {matchLabels: {kubernetes.io/metadata.name: kube-system}}
        podSelector:       {matchLabels: {k8s-app: kube-dns}}
    ports: [{protocol: UDP, port: 53}, {protocol: TCP, port: 53}]
```

## securityContext
| Setting | Why |
|---|---|
| `runAsNonRoot: true`, `runAsUser: 10001` | a container breakout as root is far worse |
| `allowPrivilegeEscalation: false` | blocks setuid tricks |
| `capabilities: {drop: ["ALL"]}` | remove Linux capabilities, add back only what's needed |
| `readOnlyRootFilesystem: true` | malware can't write; mount `emptyDir` for scratch |
| `seccompProfile: {type: RuntimeDefault}` | syscall filtering |
| `privileged: true`, `hostNetwork`, `hostPID`, `hostPath` | avoid; node-level access (book 13.1) |

## Pod Security Admission (replaced PodSecurityPolicy in 1.25)
Namespace labels `pod-security.kubernetes.io/<mode>=<level>`:
- Levels: `privileged`, `baseline`, `restricted`.
- Modes: `enforce` (reject), `warn` (client warning), `audit` (audit-log entry).
Roll out gradually: `warn`+`audit` first, then `enforce`.
On AKS also consider Azure Policy for Kubernetes (Gatekeeper/OPA) for custom rules.

## Debugging
```bash
kubectl describe networkpolicy <name> -n <ns>
kubectl get pods --show-labels
kubectl exec <pod> -- curl -s -m 3 -o /dev/null -w "%{http_code}\n" http://svc
kubectl get ns <ns> --show-labels
```
