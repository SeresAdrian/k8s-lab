# Notes: Deployments

```
Deployment --owns--> ReplicaSet (one per template version) --owns--> Pods
```
Changing the **pod template** creates a new ReplicaSet; scaling does not.

## Rolling update mechanics
- `maxSurge`: how many pods *above* desired may exist during the update.
- `maxUnavailable`: how many pods *below* desired may be unready.
- The controller scales the new RS up and the old RS down within those bounds, moving on only when new pods become **Ready**, so the **readiness probe is the safety net**. No probe = "Running" counts as ready.
- `minReadySeconds`: a pod must stay Ready this long to count as available (catches crash-after-start).
- `progressDeadlineSeconds` (default 600): after this the rollout is marked `ProgressDeadlineExceeded`. Kubernetes does **not** roll back for you.

## Commands
```bash
kubectl rollout status deploy/x --timeout=120s   # exit code != 0 on failure: use in CI
kubectl rollout history deploy/x [--revision=N]
kubectl rollout undo deploy/x [--to-revision=N]
kubectl rollout restart deploy/x                 # new rollout without spec change
kubectl rollout pause|resume deploy/x
kubectl set image deploy/x container=image:tag
```

## Strategy types
`RollingUpdate` (default) or `Recreate` (all down, then all up: downtime but never two versions).
Canary / blue-green need extra tooling (Argo Rollouts, Flagger, service mesh, Gateway API weights) or two Deployments behind one Service.
