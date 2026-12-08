# Hints

## Task 1
- `kubectl label node interview-labs-worker3 pool=gpu`
- `kubectl taint node interview-labs-worker3 sku=gpu:NoSchedule`
- If the patch says `unknown flag --subresource`, your kubectl is old: use `kubectl proxy` plus `curl --request PATCH -H "Content-Type: application/json-patch+json" --data '[...]' localhost:8001/api/v1/nodes/interview-labs-worker3/status`.

## Task 3
**L1.** `kubectl describe pod <inference-pod> -n lab04` -> Events -> `FailedScheduling`.
**L2.** The message counts nodes by reason. One reason is a *taint*, the others are *Insufficient example.com/gpu*.
**L3.** Add under `spec.template.spec`:
```yaml
tolerations:
  - {key: sku, operator: Equal, value: gpu, effect: NoSchedule}
nodeSelector:
  pool: gpu
```
**L4.** Why both? Toleration lets the pod *in*; selector makes it *go there*. Without the selector the pod could land on any other (non-GPU) node, and without the toleration it can't land on the GPU node.

## Task 5
**L1.** Count pods per zone before the third pod: zone-a=1, zone-b=1, zone-c=0. What would placing the third pod in zone-a do to the *skew*?
**L2.** The empty domain zone-c still counts when computing skew, but no pod can go there (taint).
**L3.** Add `nodeTaintsPolicy: Honor` to the constraint so nodes the pod can't tolerate are ignored when computing skew.
