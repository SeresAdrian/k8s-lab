# Solution

## Task 1
```bash
kubectl label node interview-labs-worker3 pool=gpu
kubectl taint node interview-labs-worker3 sku=gpu:NoSchedule
kubectl patch node interview-labs-worker3 --subresource=status --type=json \
  -p '[{"op":"add","path":"/status/capacity/example.com~1gpu","value":"2"}]'
```

## Task 2
The scheduler's *filter* phase drops worker3 because the pod has no toleration for `sku=gpu:NoSchedule`. So pods only land on worker and worker2.

## Task 3
Message: `0/4 nodes are available: 2 Insufficient example.com/gpu, 2 node(s) had untolerated taint(s)`. Two problems: the two plain workers have no GPUs (`Insufficient example.com/gpu`), and the other two nodes are tainted (the control-plane's own taint, and your `sku=gpu` taint on worker3, which holds the only GPUs).
Fix: `solution/inference-fixed.yaml`.
Taint/toleration = permission. Selector/affinity = attraction. Needing both is the standard pattern: taint alone doesn't force pods there; selector alone can't get them past the taint.

## Task 4
Third pod Pending: `Insufficient example.com/gpu` (only 2 advertised). This is why GPU requests are integers that cannot be overcommitted.

## Task 5
With zones a=1, b=1, c=0 the third pod would make skew 2 in a or b. Zone-c has capacity "on paper" but is tainted, so nothing can go there, and `DoNotSchedule` leaves the pod Pending.
Fix: `nodeTaintsPolicy: Honor` (see `solution/spread-fixed.yaml`) so zone-c's tainted node is not counted. Result: skew is computed across zone-a and zone-b only.
Anti-affinity vs spread: anti-affinity is binary ("not with pods that match X") and doesn't scale past one-per-domain; spread allows N per domain with a controlled skew. Use anti-affinity for "never two on one node", spread for "balance across zones".

## Task 6 (model answer)
- Taint GPU pools `sku=gpu:NoSchedule`; spot pool also `spot=true:NoSchedule`.
- Label pools `pool=gpu-ondemand` / `pool=gpu-spot`.
- Inference: tolerates only `sku=gpu`, requires `pool=gpu-ondemand`, high PriorityClass.
- Training: tolerates both, prefers spot with node affinity, low PriorityClass, checkpoints to storage, retries.
- ResourceQuota per team namespace on `requests.nvidia.com/gpu`.
- PodDisruptionBudgets for inference; spot pods expect eviction.
