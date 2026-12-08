# Solution

## Task 1: ordered events
| # | Event | Component | Meaning |
|---|---|---|---|
| 1 | ScalingReplicaSet | deployment-controller | Created a ReplicaSet with 3 replicas |
| 2 | SuccessfulCreate x3 | replicaset-controller | Created 3 Pod objects |
| 3 | Scheduled x3 | default-scheduler | Chose a node for each pod (wrote spec.nodeName) |
| 4 | Pulling / Pulled | kubelet | Pulled the image on the chosen node |
| 5 | Created / Started | kubelet | Container runtime started the container |

## Task 2
`Pod -> ReplicaSet -> Deployment`. Each controller only manages objects it owns, which also enables cascading delete via garbage collection.

## Task 3
The ReplicaSet controller. It watches pods matching its selector and compares actual to desired count. Level-triggered means it acts on the *current state* every time it syncs (and periodically re-lists), so a controller that was down simply sees the difference when it starts again.

## Task 4
`GET https://.../api/v1/namespaces/lab02/pods?limit=500`. The watch stream prints JSON lines of type `ADDED`, `MODIFIED`, `DELETED`.

## Task 5
Only the API server (and etcd peers) should reach etcd. Anyone with etcd access can read all Secrets in plain text unless encryption at rest is enabled, and can modify cluster state bypassing RBAC. Back up etcd (snapshot) or rely on the managed service (AKS does this for you).

## Task 6
`pinned` has no `Scheduled` event: setting `spec.nodeName` skips the scheduler. This also skips scheduler checks like taints and resource fit (the kubelet may still reject it).

## Task 7
The scheduler (`FailedScheduling`: 0/4 nodes available; three are unschedulable and the control-plane has a taint). The Deployment/ReplicaSet controllers succeeded, the Pods exist.

## Stretch
A node is marked `NotReady` after ~40s (node-monitor-grace-period). Pods are only evicted after the `not-ready` toleration expires (300s by default).

## Interview answers (short)
- **Who starts the container?** The kubelet, via the container runtime (containerd) through the CRI.
- **Scheduler down?** Running pods are fine; new pods stay Pending.
- **API server down?** Running workloads keep running; you cannot change anything and controllers stall.
- **etcd down?** The API server cannot read or write; same as above but worse once caches expire.
