# Solution

## Task 1
`FailedGetResourceMetric: missing request for cpu in container ... of Pod`. Utilisation is `usage / request`; without a request there's no denominator. Fix: `solution/burner-fixed.yaml`.

## Task 2
Each busy pod uses roughly one core against a 100m request (~1000%+). `ceil(1 x 1000 / 50) = 20`, capped at `maxReplicas: 5`. Growth is also bounded by scale-up policy (by default up to 100% or 4 pods per 15s, whichever is larger).

## Task 3
Default `scaleDown.stabilizationWindowSeconds: 300`: the HPA takes the highest desired-replica value seen over the last 5 minutes, which prevents flapping when load is spiky. `solution/hpa-fixed.yaml` shortens it to 30s for the lab.

## Task 4
A PDB (`solution/pdb.yaml`) constrains **voluntary** evictions (drain, upgrades, autoscaler scale-down). It does not protect against node failure, OOMKill or someone deleting pods directly.

## Task 5 (model answer)
1. Scale on a demand signal, not CPU: in-flight requests per replica, queue depth, or tokens/s; GPU utilisation can lag. Expose it with KEDA (Prometheus, Azure Service Bus, HTTP add-on) or a custom metrics adapter.
2. Pods scale first, then Cluster Autoscaler/node auto-provisioning adds GPU nodes (minutes). Keep warm headroom (low-priority placeholder pods) and tune scale-up so new pods aren't thrashing.
3. Scale-to-zero costs a cold start: node provisioning + image pull (tens of GB) + weight load. Mitigate with pre-pulled/cached images, node-local weight cache, `startupProbe` sized to load time, a minimum of 1 replica for user-facing paths, and queue-based async paths where cold start is acceptable.
