# Hints

## Task 2
```yaml
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata: {name: default-deny-ingress, namespace: lab15}
spec:
  podSelector: {}
  policyTypes: [Ingress]
```

## Task 3
**L1.** A policy only helps if its selectors match real labels. `kubectl get pods -n lab15 --show-labels`.
**L2.** `kubectl describe networkpolicy allow-frontend -n lab15`: compare the `From` pod selector with the frontend pod's labels.
**L3.** The selector says `role: frontnd`. The pod is labelled `role: frontend`.

## Task 4
Policy skeleton: `podSelector: {matchLabels: {tier: db}}`, ingress `from: [{podSelector: {matchLabels: {role: backend}}}]`, ports TCP 80.

## Task 5
**L1.** With `curl -sS -m 3`, the error says `Resolving timed out` if DNS is the problem and `Connection timed out` if the TCP connection is blocked (both exit code 28).
**L2.** With egress denied, backend can't reach kube-dns either.
**L3.** The DNS rule needs `namespaceSelector` (kube-system via `kubernetes.io/metadata.name`) **and** `podSelector` (`k8s-app: kube-dns`) in the **same** list item, ports 53 UDP and TCP.
**L4.** A second `to` item for `podSelector: {matchLabels: {tier: db}}` on TCP 80. Because only egress is listed in `policyTypes`, ingress to backend is untouched.

## Task 7
The error lists every violated field. Typical fix at container level:
```yaml
securityContext:
  runAsNonRoot: true
  runAsUser: 10001
  allowPrivilegeEscalation: false
  readOnlyRootFilesystem: true
  capabilities: {drop: ["ALL"]}
  seccompProfile: {type: RuntimeDefault}
```
(`seccompProfile` can also be at pod level.) For scratch space mount an `emptyDir`.

## Task 8
Use a new pod name (the existing `secure` pod can't be updated into an insecure one).
`kubectl label namespace lab15-psa pod-security.kubernetes.io/enforce- pod-security.kubernetes.io/warn=restricted --overwrite` (the trailing dash removes a label).
