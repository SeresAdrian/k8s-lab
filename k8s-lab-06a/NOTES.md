# Notes: ReplicaSets

```
Deployment --owns--> ReplicaSet --owns--> Pods
```
A ReplicaSet has one job: keep **N pods that match its label selector** running. It is a
level-triggered controller: it compares `spec.replicas` with the number of matching, owned,
non-terminating pods and creates or deletes the difference. It does not remember history.

## The three parts of the spec
- `replicas`: desired count
- `selector`: which pods count as "mine" (`matchLabels` and/or `matchExpressions` with `In`, `NotIn`, `Exists`, `DoesNotExist`; the old ReplicationController only had equality)
- `template`: how to build a new pod. Its labels **must** satisfy the selector (the API server rejects it otherwise)

## Ownership
- Pods created by a ReplicaSet carry `metadata.ownerReferences` (kind ReplicaSet, `controller: true`).
- A controller only **adopts** pods that match its selector and have **no controller owner**. It never steals a pod owned by another controller.
- If it has too many matching pods it deletes the surplus; if too few it creates new ones.
- Changing a pod's label so it no longer matches releases it (its owner reference is removed) and the ReplicaSet creates a replacement: **quarantine**. Nobody will clean that pod up, you must.
- `kubectl delete rs NAME --cascade=orphan` removes the ReplicaSet but leaves the pods (owner references removed). Creating a ReplicaSet with a matching selector later adopts them.
- Plain `kubectl delete rs NAME` deletes the pods too (garbage collection follows ownerReferences).

## What a ReplicaSet does NOT do
- It does **not** update existing pods when you edit the template. Only pods created afterwards use the new template.
- No rolling update, no rollback, no history. That is the Deployment's job.
- It does not check that pods are healthy beyond "exists and Ready": liveness and readiness probes live on the pods.

## Commands
```bash
kubectl get rs -n NS
kubectl describe rs NAME -n NS            # events show every create/delete
kubectl scale rs/NAME --replicas=N
kubectl get pods --show-labels
kubectl get pods -o custom-columns='N:.metadata.name,OWNER:.metadata.ownerReferences[0].name'
kubectl label pod POD key=value --overwrite
kubectl delete rs NAME --cascade=orphan
```

## When do you still write a bare ReplicaSet?
Almost never. Use a Deployment (stateless), StatefulSet (stable identity/storage), DaemonSet (one per node), Job (run to completion).
You still need to read ReplicaSets: they are what `kubectl rollout` manages and what shows up in incident debugging.
