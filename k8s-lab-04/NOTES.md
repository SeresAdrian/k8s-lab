# Notes: scheduling

## The scheduler's two phases
1. **Filter**: remove nodes that can't run the pod (resources, taints, selectors, volumes).
2. **Score**: rank the rest (spreading, affinity preferences). Highest wins; result is written to `spec.nodeName`.

## Taints (on nodes) repel; tolerations (on pods) permit
```bash
kubectl taint node <n> sku=gpu:NoSchedule        # add
kubectl taint node <n> sku=gpu:NoSchedule-       # remove (trailing dash)
```
Effects: `NoSchedule` (don't place), `PreferNoSchedule` (avoid if possible), `NoExecute` (also evict running pods).
A toleration only *allows*; it does not *attract*.

## Attract with selectors/affinity
- `nodeSelector`: simple label match.
- `nodeAffinity`: `requiredDuringSchedulingIgnoredDuringExecution` (hard) / `preferred...` (soft), with operators `In`, `NotIn`, `Exists`, `Gt`...
- `podAffinity` / `podAntiAffinity`: relative to other pods, using a `topologyKey` (hostname, zone).
- `topologySpreadConstraints`: even spread; `maxSkew` is the allowed difference between the fullest and emptiest domain.

## GPU pool pattern (AKS and anywhere)
| Piece | Purpose |
|---|---|
| node pool taint `sku=gpu:NoSchedule` | keep ordinary pods off |
| node pool label `pool=gpu` | give inference/training pods something to select |
| toleration + nodeSelector/affinity on the workload | opt in |
| `resources.limits: nvidia.com/gpu: 1` | claim a GPU (integer, via device plugin) |
| PriorityClass | inference preempts batch |
| ResourceQuota `requests.nvidia.com/gpu` | cap per team |
| spot pool: extra taint `kubernetes.azure.com/scalesetpriority=spot:NoSchedule` | only tolerant workloads |

## Reading scheduler messages
`0/4 nodes are available: 2 Insufficient example.com/gpu, 2 node(s) had untolerated taint(s)`
means: two nodes lack the resource, two are tainted. The only node with GPUs is one of the tainted ones, so you need a toleration.
