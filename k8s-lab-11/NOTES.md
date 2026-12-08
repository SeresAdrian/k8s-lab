# Notes: StatefulSets

| | Deployment | StatefulSet |
|---|---|---|
| Pod names | random suffix | `name-0`, `name-1`, ... (stable) |
| Storage | shared or none | **per-pod PVC** from `volumeClaimTemplates` |
| Network identity | none (use Service VIP) | stable DNS `pod.service.ns.svc` via **headless Service** |
| Start/stop | all at once | **ordered** (0..N-1 up, N-1..0 down) by default |
| Replacement | any new pod | same identity, same PVC |

## Pieces you must create
1. A **headless Service** (`clusterIP: None`) whose name equals `spec.serviceName`.
2. The StatefulSet with `volumeClaimTemplates`.
Pod DNS: `<pod>.<serviceName>.<ns>.svc.cluster.local`. The headless service DNS returns *all* pod IPs.

## Guarantees and non-guarantees
- At-most-one pod per identity (it will not run two `db-0`s). Cost: it won't replace a pod on a node it can't confirm dead.
- PVCs are **not deleted** automatically on scale-down or on deleting the StatefulSet, unless `persistentVolumeClaimRetentionPolicy` says so.
- A StatefulSet does **not** configure replication, failover, backups or upgrades of your database. An operator (CloudNativePG, Percona, ...) or a managed service does.

## Settings that matter
- `podManagementPolicy: OrderedReady | Parallel` (immutable)
- `updateStrategy: RollingUpdate | OnDelete`, `rollingUpdate.partition` for staged rollouts (canary by ordinal)
- `serviceName` (immutable), `volumeClaimTemplates` (immutable)
- `persistentVolumeClaimRetentionPolicy: {whenScaled, whenDeleted}: Retain | Delete`

## Commands
```bash
kubectl get sts,pods,pvc -n lab11
kubectl rollout status sts/db
kubectl delete sts db --cascade=orphan     # delete the StatefulSet but leave pods running
kubectl delete pod db-0 --force --grace-period=0   # dangerous: only if you are sure the node is gone
```
