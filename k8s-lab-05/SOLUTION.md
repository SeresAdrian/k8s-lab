# Solution

## Task 1
Root cause: Service selector is `app: webb` (typo), pods are `app: web`, so zero endpoints. Revealed by `kubectl get endpointslices -n lab05` (ENDPOINTS `<unset>`) or `kubectl get endpoints web` (`<none>`). Fix: `solution/web-service-fixed.yaml`.

## Task 2
Short names work because of the pod's search domains. CoreDNS answers on the `kube-dns` Service IP (10.96.0.10 by default). From another namespace you must use `web.lab05` (or the full name).

## Task 3
`nslookup web` returns one ClusterIP; `web-headless` returns an A record per pod IP. StatefulSets use a headless Service to give each pod a stable DNS name (`db-0.db...`).

## Task 4
`solution/services.yaml` creates both. The packet enters the control-plane node on 30080, kube-proxy DNATs it to a ready pod IP, wherever that pod lives.

## Task 5
`KUBE-SVC-xxx` has rules with `-m statistic --mode random --probability ...` jumping to one `KUBE-SEP-xxx` chain per pod; each SEP does `DNAT --to-destination <podIP>:80`. When a pod goes NotReady its EndpointSlice entry is dropped and kube-proxy removes that SEP, so no new connections go there.

## Task 6
The endpoint is removed from the Service; the ReplicaSet creates a replacement pod. Useful because you can inspect the quarantined pod (exec, copy heap dumps) without live traffic and without it being killed. Clean up with `kubectl delete pod <name>`.

## Task 7
A CNAME to `example.com`. No proxying and no ports; clients just get redirected via DNS.

## Interview checklist answer
Endpoints empty? -> selector vs labels -> readiness -> targetPort -> namespace/DNS -> NetworkPolicy.
`port` = Service's port, `targetPort` = container port, `nodePort` = port on each node.
