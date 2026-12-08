# Notes: autoscaling

| Tool | Scales | Signal |
|---|---|---|
| HPA | pod **replicas** | CPU/memory utilisation (of *requests*), custom/external metrics |
| VPA | pod **requests/limits** | observed usage (may restart pods) |
| Cluster Autoscaler | **nodes** | Pending pods that don't fit / underused nodes |
| KEDA | replicas (via HPA), incl. scale to/from zero | queue length, HTTP rate, Prometheus query, cron... |

## HPA formula
`desiredReplicas = ceil( currentReplicas x currentMetricValue / targetMetricValue )`
Utilisation = usage / **request**. No request => `<unknown>`.

## Behavior knobs (autoscaling/v2)
```yaml
behavior:
  scaleUp:   {stabilizationWindowSeconds: 0,   policies: [{type: Percent, value: 100, periodSeconds: 15}]}
  scaleDown: {stabilizationWindowSeconds: 300, policies: [{type: Percent, value: 100, periodSeconds: 15}]}
```
Scale-down waits for the window to avoid flapping: it uses the *highest* recommendation in the window.

## The chain
Load up -> HPA adds pods -> pods Pending (no room) -> Cluster Autoscaler adds a node -> pods schedule.
New nodes take minutes (GPU nodes more). Mitigate with over-provisioning (low-priority placeholder pods), warm pools or node auto-provisioning.

## PodDisruptionBudget
Limits *voluntary* disruptions (drain, upgrade, scale-down evictions) so at least N pods (or at most M unavailable) stay up. Does not stop node crashes or OOM kills.

## Commands
```bash
kubectl top nodes / pods
kubectl get hpa -w
kubectl describe hpa <name>      # Conditions: AbleToScale, ScalingActive, ScalingLimited
kubectl autoscale deploy x --cpu-percent=50 --min=1 --max=5
```
