# Lab 11: StatefulSets (stable identity, per-pod storage, ordering)

**Interview topic:** StatefulSet vs Deployment, headless Service DNS, volumeClaimTemplates, ordered rollout, node-failure behavior
**Book:** ch. 10 "StatefulSets" (printed pp. 280-307)
**Time:** 60 minutes
**Namespace:** `lab11`

## Why this matters
"Can you run a database on Kubernetes?" The strong answer explains exactly what a StatefulSet
guarantees (and what it doesn't), and when a managed service is the better call.

## Setup
```bash
kubectl create namespace lab11
kubectl apply -f starter/db.yaml
kubectl run tester -n lab11 --image=busybox:1.28 --restart=Never --command -- sleep 3600
kubectl get pods -n lab11 -w            # watch the ORDER pods appear
```

## Homework

### Task 1: Order and identity
1. The pods start one at a time: `db-0`, then `db-1`, then `db-2`. What must be true of `db-0` before `db-1` is created?
2. List PVCs: `kubectl get pvc -n lab11`. How many? What are they called and how do their names relate to the pod names?
3. Each pod writes its own hostname to its volume. Read it: `kubectl exec -n lab11 db-1 -- cat /data/id`.

### Task 2: Per-pod DNS (troubleshooting)
Each pod should be reachable as `db-0.db.lab11.svc.cluster.local`.
1. `kubectl exec -n lab11 tester -- nslookup db-0.db` fails.
2. Find out why. Compare `kubectl get svc -n lab11` with `kubectl get sts db -n lab11 -o jsonpath='{.spec.serviceName}'` and read `kubectl explain statefulset.spec.serviceName`.
3. Fix it. Note `serviceName` is **immutable**: you must delete and re-create the StatefulSet. Before you do: what will happen to the PVCs when you delete the StatefulSet? Check after!
4. Confirm `nslookup db-0.db` and `nslookup db` (headless: returns all three pod IPs).

### Task 3: Identity survives pod death
Delete `db-1`. It is recreated with the **same name and the same PVC**. Prove the data is still there (`cat /data/id` — and write an extra file first so you can tell it wasn't re-created fresh). Compare with deleting a pod of a *Deployment*.

### Task 4: Scale down and up
1. `kubectl scale sts db -n lab11 --replicas=1`, then back to 3. Which PVCs exist in between? Is the old data back?
2. Why does Kubernetes **keep PVCs** on scale-down by default? Who cleans them up?
3. Set `persistentVolumeClaimRetentionPolicy` to `whenScaled: Delete, whenDeleted: Retain` (see `solution/db-fixed.yaml`) and repeat. What changed?

### Task 5: Ordered vs Parallel
`podManagementPolicy: Parallel` starts all pods at once. When is ordering important (e.g. a replica must join the primary) and when is it a handicap (e.g. a sharded cache)? Try it: it is immutable, so delete and re-create the StatefulSet; **PVCs from before are reused** (check the pod's file).

### Stretch: node failure (read first, it takes minutes)
StatefulSets guarantee **at most one** pod per identity. If a node dies without the kubelet confirming, the controller cannot know the pod is gone, so it will *not* start a replacement.
Try (optional): `docker stop <node holding db-0>`, watch for ~6 minutes. Then `kubectl delete pod db-0 -n lab11 --force --grace-period=0`. What did you risk by force-deleting? Restore with `docker start`.

### Design (my-answers.md)
List three reasons you would *not* run PostgreSQL yourself on AKS and instead use a managed service, and one reason you would.

## Done when
```bash
./verify.sh
```

## Cleanup
```bash
kubectl delete namespace lab11     # also deletes PVCs (namespaced). The PVs follow the StorageClass reclaim policy.
```

## Interview questions to rehearse aloud
- Deployment vs StatefulSet: three differences.
- Why does a StatefulSet need a headless Service?
- A StatefulSet pod is stuck `Terminating`/`Unknown` on a dead node. What do you do and what's the risk?
- Are PVCs deleted when you delete the StatefulSet?
