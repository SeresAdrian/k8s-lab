# Notes: storage

```
Pod --mounts--> PVC (a request) --binds--> PV (the actual volume) --created by--> StorageClass provisioner
```

| Object | Who creates it | Purpose |
|---|---|---|
| StorageClass | admin | "how to make a disk of kind X" (provisioner, parameters, reclaim, binding mode) |
| PVC | app owner | "I need 10Gi RWO of class X" |
| PV | provisioner (dynamic) or admin (static) | the real volume; has `nodeAffinity` if zonal/local |

## volumeBindingMode
- `Immediate`: PV is created as soon as the PVC is, possibly in the wrong zone.
- `WaitForFirstConsumer`: wait until a pod is scheduled, then create the volume where the pod runs (**use this for zonal disks**).

## Access modes
- `ReadWriteOnce` (RWO): one *node* at a time (Azure Disk).
- `ReadWriteMany` (RWX): many nodes (Azure Files, NFS, CephFS).
- `ReadWriteOncePod` (RWOP): exactly one pod.

## Reclaim policy
- `Delete`: PV and underlying disk removed with the PVC.
- `Retain`: PV becomes `Released`; data stays; an admin must clean up (`claimRef` removal) to reuse.

## The zonal-disk trap
A zonal PV has `nodeAffinity` for its zone. The pod can only run in that zone. If that zone has no schedulable node (upgrade, scale-in, taint), the pod is Pending with `didn't match PersistentVolume's node affinity` (older versions: `volume node affinity conflict`).
Mitigations: node pools in every zone, `WaitForFirstConsumer`, zone-redundant disks (ZRS), or storage that isn't zone-bound (Azure Files, NFS, Blob).

## AKS StorageClasses (typical)
`managed-csi` (Azure Disk, LRS), `managed-csi-premium`, `azurefile-csi`, `azureblob-fuse`.

## Commands
```bash
kubectl get pvc,pv
kubectl describe pvc <name>        # events show provisioning errors
kubectl get pv <name> -o jsonpath='{.spec.nodeAffinity}'
kubectl patch pv <name> -p '{"spec":{"claimRef":null}}'    # make a Released PV Available again
```
