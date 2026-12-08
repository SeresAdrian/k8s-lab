# Solution

## Task 1
Full name `modelservers.ai.example.com`, short name `ms`, group/version `ai.example.com/v1`. The schema is under `versions[].schema.openAPIV3Schema`; `subresources.status` enables `/status`. Separate status keeps user-written `spec` and controller-written `status` from overwriting each other (and allows separate RBAC).

## Task 2
The API server only stores it. A CRD gives the object a *shape*; a controller gives it *behaviour*.

## Task 3
`solution/crd.yaml` adds `minimum: 1`, `maximum: 10`, `default: 1`. The API server now rejects `replicas: 50` (`should be less than or equal to 10`) and defaults a missing value to 1. Schema validation runs in the API server for every client (kubectl, GitOps, other controllers); logic inside the controller only runs after the bad object is already stored.

## Task 4
`solution/controller.sh`. Key points: idempotent (`kubectl apply` of the desired Deployment each pass), ownerReferences set, status written back.

## Task 5
Within one pass (about 3s) the controller scales the Deployment back to `spec.replicas`. The loop is level-triggered: it compares current state with desired state each time rather than reacting to a specific event, so it self-heals from any drift (or missed events).

## Task 6
The Deployment disappears even though the controller isn't running: the **garbage collector** in kube-controller-manager deletes objects whose owner no longer exists, because of `ownerReferences`. Without them the Deployment would be orphaned and keep running.

## Task 7 (model answers)
1. Watches/informers with local cache (not polling), rate-limited work queues with retry/backoff, finalizers for external cleanup, leader election for HA, status conditions and Events, metrics, handling many versions.
2. Write an operator when you need ongoing reconciliation, domain logic, or day-2 operations (upgrades, failover, backups, scaling from custom signals). A Helm chart is enough for templated install with no runtime logic.
3. KubeRay: `RayCluster`, `RayJob`, `RayService`. Kubeflow Training Operator: `PyTorchJob`, `TFJob`. Others: Volcano `Job`/`Queue`, Kueue `ClusterQueue`/`Workload`, NVIDIA GPU Operator `ClusterPolicy`.
