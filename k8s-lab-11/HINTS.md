# Hints

## Task 2
**L1.** Pods get a `subdomain` equal to the StatefulSet's `serviceName`. DNS records exist only if a *headless Service of that exact name* exists.
**L2.** `kubectl get svc -n lab11` shows a service called `db`. What does `serviceName` say?
**L3.** `serviceName: db-svc` has no matching Service. Change it to `db`, then `kubectl delete sts db -n lab11` and `kubectl apply -f ...` again.
**L4.** After deleting the StatefulSet, `kubectl get pvc -n lab11` still lists all PVCs; the new StatefulSet re-attaches to them.

## Task 4
PVC retention policy goes under the StatefulSet `spec`:
```yaml
persistentVolumeClaimRetentionPolicy:
  whenScaled: Delete
  whenDeleted: Retain
```
This is a mutable field, so `kubectl apply` works.

## Task 5
`podManagementPolicy` cannot be patched: delete and re-create (with `--cascade=orphan` if you want the pods to keep running during the swap).
