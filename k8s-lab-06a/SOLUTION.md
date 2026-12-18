# Solution

## Task 1
The API server says `selector` does not match template `labels`: the template has `app: webb` (typo). Fixed file: `solution/web-rs.yaml` (it already uses nginx:1.28 for the final state).
The selector is how the controller finds "its" pods; if the template produced pods that don't match, the controller would create pods forever without ever seeing them. So validation forbids it.

## Task 2
The ReplicaSet controller in `kube-controller-manager` (events show `replicaset-controller`). It is level-triggered: after any change to its pods it recounts matching pods and compares with `spec.replicas`. The delete is not a command to "recreate"; it is a change that makes actual (2) differ from desired (3).

## Task 3
Scaling down chooses victims by a ranking: pods not scheduled or not Ready go first, then (among equals) newer pods tend to go before older ones. Your exact observation depends on the state, but you should see unready/new pods being preferred over old Ready ones.

## Task 4
The ReplicaSet adopts any pod that matches its selector and has no controller owner. It briefly counted four pods for three desired, so it deleted one; here it deleted `stray`. Events show `Deleted pod: stray`. Lesson: labels are the only link, so a stray pod with a matching label gets absorbed (and can be deleted).

## Task 5
`--cascade=orphan` deletes only the ReplicaSet; the pods stay and lose their ownerReferences. Re-applying a ReplicaSet with the same selector adopts them: same pod names, no restarts. Use it to replace or reconfigure a controller without bouncing its pods (for example migrating controller definitions).

## Task 6
Relabel a pod to `app=web-debug`: the selector no longer matches, the ReplicaSet releases it (ownerReferences removed) and creates a replacement, so the service keeps its capacity. The sick pod stays Running for `exec`, logs, `kubectl debug`, heap dumps. Remember: if a Service selects on `app=web` the pod also leaves the Service (good, it stops taking traffic). Remember to delete it afterwards, nobody else will.

## Task 7
The `canary` selector uses `matchExpressions ... In [web, web-debug]`, which includes the quarantine label. At creation time the quarantined pod was the only pod matching without an owner, so `canary` (1 replica) adopted it and never created its own. It left the other three alone because they are already controlled by `web`: a controller adopts only ownerless pods.
Release it with `kubectl delete rs canary -n lab06a --cascade=orphan` (a plain delete would delete the adopted pod too). Fixed selector: `solution/canary-rs-fixed.yaml` uses a distinct label.

## Task 8
The ReplicaSet only uses the template when it **creates** pods; existing pods are not touched. After `set image` the three old pods still ran 1.27 until you deleted them one by one, and each replacement came up on 1.28. That is a manual, unsafe update: no surge, no readiness gating, no rollback.
A Deployment adds a new ReplicaSet per template version and scales new up and old down within `maxSurge`/`maxUnavailable`, waits for readiness, keeps history and supports `rollout undo`. That is lab 06.

## Interview answers (model)
- **ReplicaSet vs Deployment:** the ReplicaSet keeps N identical pods alive using a selector. A Deployment manages ReplicaSets, one per pod-template version, to give rolling updates, rollback and history. You almost never create ReplicaSets directly.
- **How does it know which pods are its own:** label selector plus ownerReferences. It adopts ownerless pods that match, and deletes surplus ones.
- **Take a bad replica out without losing it:** change one label so the selector no longer matches. The ReplicaSet starts a replacement, the Service drops the pod, and the original stays for debugging. Clean it up afterwards.
- **Pod came back after I deleted it:** the ReplicaSet controller compares actual and desired count in a reconcile loop and creates a new pod.
