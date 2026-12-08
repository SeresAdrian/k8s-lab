# Notes: CRDs and controllers

```
CRD (schema)  +  controller (behaviour)  =  operator
```
- **CRD**: registers a new resource type with the API server. Stored in etcd like any object. Gets kubectl, RBAC, watch, validation for free.
- **Custom resource (CR)**: an instance of it.
- **Controller**: a program that watches CRs (and the things it creates) and reconciles actual state to desired state.

## Reconcile loop (must be idempotent and level-triggered)
```
loop:
  desired = read CR spec
  actual  = read what exists (Deployment, ...)
  if actual != desired: create/update/delete to converge
  write observed state to CR status
```
Run it on every event *and* periodically; never assume you saw every event.

## CRD schema essentials
```yaml
spec:
  group: ai.example.com
  scope: Namespaced
  names: {kind: ModelServer, plural: modelservers, singular: modelserver, shortNames: [ms]}
  versions:
    - name: v1
      served: true
      storage: true
      schema:
        openAPIV3Schema:
          type: object
          properties:
            spec:
              type: object
              required: [model]
              properties:
                model:    {type: string}
                replicas: {type: integer, minimum: 1, maximum: 10, default: 1}
      subresources: {status: {}}
      additionalPrinterColumns: [...]
```
- `subresources.status`: status is updated separately (`--subresource=status`), so users editing spec can't clobber it, and controllers can't accidentally change spec. RBAC can be separate too.
- For smarter validation: CEL rules (`x-kubernetes-validations`), admission webhooks.

## ownerReferences and GC
A child with `ownerReferences: [{uid: <owner uid>, controller: true, blockOwnerDeletion: true, ...}]` is garbage-collected when the owner is deleted. Always set it on things your controller creates.

## Finalizers
Strings on an object that block deletion until a controller removes them: used to clean up external resources (cloud disks, DNS).

## Building real ones
Go: kubebuilder / operator-sdk (controller-runtime). Python: kopf. Use informers (watch + cache), work queues with retries, leader election for HA.

## Handy
```bash
kubectl get crd
kubectl explain <kind>.spec
kubectl get modelservers -n lab14 -o yaml
kubectl patch modelserver demo -n lab14 --type=merge -p '{"spec":{"replicas":3}}'
kubectl patch modelserver demo -n lab14 --subresource=status --type=merge -p '{"status":{"readyReplicas":2}}'
```
