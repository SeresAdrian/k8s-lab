# Lab 06a: ReplicaSets (do this right BEFORE lab 06)

**Interview topic:** what a ReplicaSet is, selectors and ownership, self-healing, why you rarely use one directly, and the "quarantine a pod" debugging trick
**Book:** ch. 4.2-4.3 "ReplicationControllers" and "Using ReplicaSets instead of ReplicationControllers" (printed pp. 90-108)
**Time:** 45 minutes
**Namespace:** `lab06a`

(The folder is called `06a` so your existing lab numbers and answers do not change. Lab 06 Deployments builds directly on this one.)

## Why this matters
Interviewers love "what is the difference between a Deployment and a ReplicaSet?" and "a pod keeps
crashing in production, how do you keep it for debugging without the cluster replacing it?".
The book's replication controller is the old name; the ReplicaSet is what runs today, underneath
every Deployment.

## Setup
```bash
kubectl config current-context        # must print kind-interview-labs
kubectl create namespace lab06a
```

## Homework

### Task 1: Create a ReplicaSet (troubleshooting)
`kubectl apply -f starter/web-rs.yaml`. It is rejected. Read the error, find the bug, fix the file, apply again. Then:
`kubectl get rs,pods -n lab06a --show-labels`
In `my-answers.md`: what is the `selector` for, and why must it match the template labels?

### Task 2: Self-healing
In one terminal run `kubectl get pods -n lab06a -w`. In another delete one pod. Then read `kubectl describe rs web -n lab06a` (Events).
Which component created the replacement? Does it react to "a delete event" or compare desired against actual? (Think back to lab 02.)

### Task 3: Scale
`kubectl scale rs/web --replicas=5 -n lab06a`, then `--replicas=2`, then back to `3`. Which pods were removed when scaling down? Look at their ages and readiness.

### Task 4: The stray pod
`kubectl apply -f starter/stray-pod.yaml`. It has the label `app=web` but you created it by hand.
Watch what happens within a few seconds (`kubectl get pods -n lab06a -L app`, `kubectl describe rs web -n lab06a`). Why? Check `ownerReferences` of the pods:
`kubectl get pods -n lab06a -o custom-columns='N:.metadata.name,OWNER:.metadata.ownerReferences[0].name'`

### Task 5: Delete the ReplicaSet but keep the pods
1. `kubectl delete rs web -n lab06a --cascade=orphan`. Are the pods still there? Who owns them now?
2. Re-apply `starter/web-rs.yaml` (your fixed version). Do you get new pods or the old ones? Compare pod names before and after.
3. In what real situation do you want `--cascade=orphan`? (Hint: replacing a controller without restarting its pods.)

### Task 6: Quarantine a pod (the debugging trick)
Pick one pod of the ReplicaSet and change its label so it no longer matches:
`kubectl label pod <name> -n lab06a app=web-debug --overwrite`
What does the ReplicaSet do? What happened to the pod's `ownerReferences`? Is the pod still running? Why is this useful when a replica misbehaves in production? What must you remember to do afterwards?

### Task 7: The overlapping selector (troubleshooting)
A colleague adds `starter/overlap-rs.yaml` (a ReplicaSet named `canary`, 1 replica). Apply it and look at the pods again (`kubectl get pods -n lab06a -o custom-columns='N:.metadata.name,LABEL:.metadata.labels.app,OWNER:.metadata.ownerReferences[0].name'`).
Your quarantined pod got a new owner. Why? Why did `canary` not touch the three other pods?
Then clean up properly: release the quarantined pod **without killing it** and remove the `canary` ReplicaSet. Finally compare with `solution/canary-rs-fixed.yaml` only after you have a theory.

### Task 8: Changing the template
1. Change the image of the ReplicaSet to `nginx:1.28`: `kubectl set image rs/web nginx=nginx:1.28 -n lab06a`.
2. Look at the images of the running pods (`-o custom-columns='N:.metadata.name,IMAGE:.spec.containers[0].image'`). Did anything change?
3. Get all pods of the ReplicaSet onto 1.28 **using only pod deletes**. What is wrong with this as an update strategy, and what does a Deployment add? (You'll see it in lab 06.)

## Target state (what `verify.sh` checks)
- ReplicaSet `web`: 3 replicas ready, template image `nginx:1.28`, all its pods on `nginx:1.28` and owned by it
- no other ReplicaSet in the namespace
- exactly one running pod labelled `app=web-debug` with no owner
- no `TODO` left in `my-answers.md`

## Done when
```bash
./verify.sh
```

## Cleanup
```bash
kubectl delete namespace lab06a
```

## Interview questions to rehearse aloud
- What is the difference between a ReplicaSet and a Deployment? Why does `kubectl get rs` show several ReplicaSets for one Deployment?
- What does a ReplicaSet use to decide which pods are "its" pods? What happens if two ReplicaSets select the same pods?
- A replica of your inference service is returning garbage but not crashing. How do you take it out of rotation and still inspect it, without the cluster replacing it?
- You deleted a pod and it came back. Who brought it back, and how does it know?
- ReplicaSet vs ReplicationController vs StatefulSet vs DaemonSet: when each?
