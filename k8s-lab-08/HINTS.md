# Hints

## Task 1
`kubectl describe pvc data -n lab08` says `waiting for first consumer to be created before binding`. That is `WaitForFirstConsumer`: the volume is created where the pod lands.

## Task 2
`kubectl get pv -o jsonpath='{.items[0].spec.nodeAffinity.required.nodeSelectorTerms[0].matchExpressions[0].values}'` prints the node name. `docker exec <node> ls -R /var/local-path-provisioner` lists the folder.

## Task 3
**L1.** `kubectl describe pod reader -n lab08` -> Events.
**L2.** Look for `didn't match PersistentVolume's node affinity` (older Kubernetes versions say `volume node affinity conflict`).
**L3.** The PV can only be used from one node (like an Azure Disk in one zone). With that node cordoned, no node satisfies both "schedulable" and "has the volume".

## Task 4
StorageClass skeleton:
```yaml
apiVersion: storage.k8s.io/v1
kind: StorageClass
metadata: {name: keep}
provisioner: rancher.io/local-path
reclaimPolicy: Retain
volumeBindingMode: WaitForFirstConsumer
```
`kubectl get sc standard -o yaml` shows the exact provisioner string to copy.
