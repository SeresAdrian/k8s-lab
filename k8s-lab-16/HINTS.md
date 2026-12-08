# Hints

## Task 2
The `inference` pods need **both** a toleration for `sku=gpu:NoSchedule` and a `nodeSelector` of `pool: gpu` (compare lab 04). `web` needs neither, and must have no toleration.

## Task 3 (the pod prints "webhook did not inject")
**L1.** The Workload Identity webhook only mutates pods that opt in. How does a pod opt in?
**L2.** Look at `metadata.labels` of the pod in `starter/wi-pod.yaml.tpl`. The required label is `azure.workload.identity/use: "true"` (the value must be the string "true").
**L3.** After that, the next failure is the identity: the ServiceAccount must carry the annotation `azure.workload.identity/client-id: <client id of the managed identity>`. (`.rendered` has the client id substituted for `${CLIENT_ID}`.)
**L4.** If login works but reading the secret returns `Forbidden`, the role assignment may still be propagating (wait a few minutes) or the identity lacks `Key Vault Secrets User` on the vault scope.
Federated credential subject must equal `system:serviceaccount:lab16:wi-sa` exactly, and the issuer must be the cluster's OIDC issuer URL.

## Task 4
`kubectl get scaledobject -n lab16` shows READY and ACTIVE. If ACTIVE is `False` your cron window isn't "now" (UTC): check the rendered start/end minutes and the timezone.
