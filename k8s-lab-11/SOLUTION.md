# Solution

## Task 1
`db-1` is created only after `db-0` is Running **and Ready** (OrderedReady). PVCs are named `<template>-<pod>`: `data-db-0`, `data-db-1`, `data-db-2`.

## Task 2
`serviceName: db-svc` doesn't match the Service `db`, so pods get subdomain `db-svc` and no DNS records. Fix: `serviceName: db` (`solution/db-fixed.yaml`), delete and re-apply the StatefulSet. The PVCs remain after deleting the StatefulSet and are re-used.

## Task 3
Same name, same PVC, same data: that is the identity guarantee. A Deployment pod would come back with a new random name and (if it used a shared PVC) no stable per-pod state.

## Task 4
After scaling to 1, `data-db-1` and `data-db-2` remain (retained by default so that scaling back up restores data and so you don't lose data by accident). With `whenScaled: Delete`, the PVCs of removed pods are deleted, and scaling up again gives fresh, empty volumes.

## Task 5
Ordered is needed for clusters where a replica must join an existing primary or bootstrap in sequence. Parallel suits independent shards and speeds up start/updates. Existing PVCs are reused either way.

## Stretch
The StatefulSet controller will not replace a pod it cannot prove has stopped. Force-deleting removes the object from the API immediately without confirming the process is dead: if the node is merely partitioned, you may now have two `db-0`s writing to the same data. Only force-delete when you are sure the node is gone (power off / fence it).

## Design answer (model)
Don't self-host when: you need HA/failover, point-in-time backup and restore, patching and upgrades, and an SLA, because you would have to build and operate all of those. Do self-host when: you need a database version/extension/tuning the managed service can't offer, or must run air-gapped/in-cluster for a very specific latency or compliance reason, and you have an operator and a tested backup/restore process.
