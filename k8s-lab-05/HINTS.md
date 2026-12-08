# Hints

## Task 1
**L1.** `kubectl get endpointslices -n lab05` (or `kubectl get endpoints web -n lab05`): is the ENDPOINTS column filled?
**L2.** Compare `kubectl get svc web -n lab05 -o jsonpath='{.spec.selector}'` with `kubectl get pods -n lab05 --show-labels`.
**L3.** Read both strings character by character. One of them has an extra letter.
**L4.** `kubectl patch svc web -n lab05 -p '{"spec":{"selector":{"app":"web"}}}'` (or edit and re-apply).

## Task 2
`nslookup` returns the Service's ClusterIP. `ndots:5` means names with fewer than 5 dots are tried with each search domain first.

## Task 4
If curl hangs, confirm the Service shows `30080` under PORT(S) and that endpoints exist. The host mapping lands on the control-plane container; kube-proxy there forwards to a pod on any node.

## Task 5
`iptables-save -t nat | grep lab05/web` shows chains named `KUBE-SVC-...` (service) and `KUBE-SEP-...` (service endpoint, one per pod). Look for `-j DNAT --to-destination <podIP>:80`.

## Task 6
Labels are the only link between a Deployment's ReplicaSet and its pods. Removing the label orphans the pod, so the ReplicaSet creates a replacement. The orphan keeps running but receives no traffic.
