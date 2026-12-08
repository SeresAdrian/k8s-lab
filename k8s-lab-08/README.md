# Lab 08: Persistent storage (PV, PVC, StorageClass) and the zonal-disk trap

**Interview topic:** volumes vs PVs, dynamic provisioning, reclaim policy, volume node affinity, why a pod can't move with its disk
**Book:** ch. 6 "Volumes" (printed pp. 159-190), especially 6.5-6.6
**Time:** 60 minutes
**Namespace:** `lab08`

## Why this matters
On AKS an Azure Disk lives in **one zone** and attaches to **one node**. The classic incident:
"after a node upgrade the pod is stuck Pending: *volume node affinity conflict*" (current Kubernetes words it as *didn't match PersistentVolume's node affinity*). kind's default
storage (local-path) behaves the same way: the volume is pinned to a node. You will reproduce the trap.

## Setup
```bash
kubectl create namespace lab08
kubectl get storageclass          # note the default class, provisioner and volumeBindingMode
```

## Homework

### Task 1: PVC first, pod second
1. `kubectl apply -f starter/pvc.yaml` then `kubectl get pvc -n lab08`. It is `Pending`. **Why is that not an error?** (Look at the StorageClass `VOLUMEBINDINGMODE`.)
2. `kubectl apply -f starter/writer-pod.yaml`. Watch the PVC become `Bound` and a PV appear.
3. Write data: `kubectl exec -n lab08 writer -- sh -c 'echo hello > /data/hello.txt'`.

### Task 2: Data outlives the pod
1. Delete the pod `writer`. The PVC is still there.
2. Create the pod from `starter/reader-pod.yaml` and read the file back. 
3. Inspect the PV: `kubectl get pv -o yaml`. Find `nodeAffinity`: which node is the data pinned to? Find the folder on that node: `docker exec <node> ls /var/local-path-provisioner`.

### Task 3: The trap (troubleshooting)
1. Delete the `reader` pod. **Cordon** the node that holds the data (`kubectl cordon <node>`).
2. Re-apply `starter/reader-pod.yaml`. The pod is Pending. Read the scheduler's reason in `kubectl describe pod reader -n lab08`.
3. Explain why the scheduler cannot just pick another node. Map it to Azure: what are the three realistic ways to avoid the problem on AKS (zones, ZRS disks, shared storage like Azure Files/NFS/Blob, WaitForFirstConsumer, per-zone node pools)?
4. `kubectl uncordon <node>` and confirm the pod starts.

### Task 4: Reclaim policy
1. Delete pod `reader` and the PVC `data`. What happens to the PV and to the folder on the node? (Default policy: `Delete`.)
2. Write a StorageClass `keep` with the same provisioner as `standard` (`rancher.io/local-path`), `reclaimPolicy: Retain` and `volumeBindingMode: WaitForFirstConsumer`.
3. Create a PVC `precious` using it and a pod that writes a file. Delete the pod and PVC. Now the PV is `Released` and the data folder is still on the node. 
4. How would you make that PV reusable (hint: `claimRef`)? When would you want Retain in production?

### Task 5: emptyDir is not persistence
Apply `starter/emptydir.yaml` (two containers sharing an `emptyDir`). Show that a sidecar can write what the main container reads. Delete the pod: is the data still there? What survives a *container* restart vs a *pod* deletion?

### Task 6: Design question (my-answers.md)
You must serve a 30 GB model from 10 inference replicas spread over 3 zones on AKS. Compare: baking weights into the image, an Azure Disk per pod, Azure Files/NFS (RWX), Blob via CSI plus a local cache, and an init container that downloads to `emptyDir`. Give your pick and the failure mode of each.

## Done when
```bash
./verify.sh
```

## Cleanup
```bash
kubectl uncordon $(kubectl get nodes -o name) 2>/dev/null
kubectl delete namespace lab08
kubectl delete pv --all    # careful: only because this is a throwaway lab cluster
kubectl delete storageclass keep
```

## Interview questions to rehearse aloud
- What is the difference between a PV, a PVC and a StorageClass?
- What does `WaitForFirstConsumer` do and why is it important with zonal disks?
- What do ReadWriteOnce and ReadWriteMany mean? Which Azure storage supports which?
- A StatefulSet pod is stuck Pending after a node-pool upgrade with "volume node affinity conflict" / "didn't match PersistentVolume's node affinity"? Causes and fixes?
