# Notes: the apply chain

```
kubectl apply
   |  HTTPS
   v
API server: authenticate -> authorize (RBAC) -> admission (mutate, validate) -> persist to etcd
   |  (watch event)
   v
Deployment controller   -> creates a ReplicaSet           (event: ScalingReplicaSet)
ReplicaSet controller   -> creates Pod objects            (event: SuccessfulCreate)
Scheduler               -> picks a node, sets nodeName    (event: Scheduled)
kubelet (on that node)  -> pulls image, starts via CRI    (events: Pulling, Pulled, Created, Started)
CNI plugin              -> gives the pod an IP
kubelet readiness probe -> pod Ready -> EndpointSlice -> kube-proxy updates rules -> traffic flows
```

Key ideas
- **Components never call each other.** They all talk only to the API server and *watch* for changes.
- **Desired state vs actual state.** Controllers run a loop: observe, diff, act. This is "level-triggered": they react to the *current state*, not only to individual events, so missed events don't matter.
- **etcd is the only source of truth** and only the API server talks to it.
- **ownerReferences** link Pod -> ReplicaSet -> Deployment. Deleting the owner garbage-collects the children.
- **Optimistic concurrency:** every object has a `resourceVersion`; a stale update fails with a conflict.

## Handy
```bash
kubectl get events -n lab02 --sort-by=.lastTimestamp
kubectl explain pod.spec.nodeName
kubectl api-resources
kubectl get pod <p> -o yaml | less
```
