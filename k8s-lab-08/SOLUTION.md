# Solution

## Task 1
`WaitForFirstConsumer`: Kubernetes delays creating the volume until a pod is scheduled, so it can choose a location compatible with the pod (right zone/node). `Pending` is correct and expected.

## Task 2
The PV has `nodeAffinity` to one node (local-path). The data folder is on that node under `/var/local-path-provisioner/pvc-...`.

## Task 3
Event: `0/4 nodes are available: 1 node(s) had untolerated taint(s), 1 node(s) were unschedulable, 2 node(s) didn't match PersistentVolume's node affinity.` (older versions: `volume node affinity conflict`). The only node that can mount the volume is cordoned. This is exactly the Azure Disk zone problem.
Azure fixes: (1) a node pool per zone (or zone-spanning pool with enough nodes) so a node always exists in the disk's zone; (2) `WaitForFirstConsumer` so the disk is created where the pod first lands; (3) ZRS disks (zone-redundant, can attach in any zone of the region); (4) non-zonal shared storage (Azure Files NFS/SMB, Blob CSI) for RWX/model weights.

## Task 4
`Delete` policy removes both PV and the node folder when the PVC is deleted. With `solution/storageclass-keep.yaml` the PV becomes `Released` and the folder remains. To reuse: `kubectl patch pv <pv> -p '{"spec":{"claimRef":null}}'` (or restore from the data manually). Use Retain for data that must survive accidental PVC deletion (databases).

## Task 5
emptyDir lives as long as the **pod**: survives container restarts, lost on pod deletion/rescheduling. Good for scratch space, caches and sharing between containers.

## Task 6 (model answer)
- Image-baked weights: simple, immutable, huge images, slow pulls, cached per node (fine with pre-pulled image or an artifact cache).
- Azure Disk per pod: zonal trap, and 10 copies of 30 GB.
- Azure Files/NFS RWX: one copy, shared, throughput limits and latency.
- Blob CSI + local cache: cheap, good for read-mostly weights; cache cold-start cost.
- Init container -> emptyDir: independent of storage class, but every pod download time on each start.
Typical pick: RWX or Blob as the source of truth plus node-local NVMe cache (or pre-pulled images), with `startupProbe` sized to load time.
