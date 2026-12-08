# Hints

## Task 2
The file in `/etc/app/app.properties` is a symlink swap done by the kubelet; expect up to ~60-90s. If nothing changes after 3 minutes, check you updated the right ConfigMap (`kubectl get cm app-config -n lab12 -o yaml`).

## Task 3
`kubectl create secret generic db-creds -n lab12 --from-literal=username=app --from-literal=password=s3cr3t-lab`

## Task 4
**L1.** `kubectl describe pod broken-cfg -n lab12` -> Events.
**L2.** Event 1: `couldn't find key LOGLEVEL in ConfigMap lab12/app-config`. The key in the ConfigMap is `LOG_LEVEL`.
**L3.** After fixing that, the next event is about a Secret that doesn't exist yet. Create it (Task 3) or mark the reference `optional: true` if the app tolerates absence.
**L4.** Env var references can't be changed on a live pod; delete and re-apply the pod.

## Task 5
`kubectl apply` of a changed immutable ConfigMap fails with `field is immutable`. Create `frozen-v2` and update the workload to use it.
