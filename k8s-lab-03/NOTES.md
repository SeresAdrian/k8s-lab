# Notes: resources

| | Requests | Limits |
|---|---|---|
| Used by | **Scheduler** (placement) and cgroup shares | **Kernel** (enforcement) |
| CPU over limit | n/a | **Throttled** (slow, never killed) |
| Memory over limit | n/a | **OOMKilled** (exit code 137) |
| Unit | cpu: `100m` = 0.1 core; memory: `64Mi` | same |

## QoS classes (computed, not set)
| Class | Rule | Eviction order |
|---|---|---|
| Guaranteed | every container has requests == limits for cpu AND memory | last |
| Burstable | at least one request or limit, but not Guaranteed | middle |
| BestEffort | nothing set | first |
Ties inside a class are broken by OOM score (memory usage relative to request).

## Diagnosing
```bash
kubectl describe pod <p>                     # Last State: Terminated, Reason: OOMKilled, Exit Code: 137
kubectl get pod <p> -o jsonpath='{.status.containerStatuses[0].lastState}'
kubectl describe node <n>                    # Allocated resources (requests/limits vs allocatable)
kubectl top pod / node                       # needs metrics-server (lab 09)
```
Pending + `FailedScheduling: Insufficient cpu` -> requests larger than any node has free.

## Guardrails
- **LimitRange**: per-namespace defaults and min/max per container.
- **ResourceQuota**: per-namespace totals. If a quota covers cpu/memory, pods *must* specify them (or get defaults from a LimitRange).

## GPUs
Extended resources (`nvidia.com/gpu`): integers only, set under `limits`, no overcommit by default.
