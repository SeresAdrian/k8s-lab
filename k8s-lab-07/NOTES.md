# Notes: probes

| Probe | Question | On failure | Typical use |
|---|---|---|---|
| **startup** | "has it finished booting?" | container restarted after `failureThreshold x periodSeconds` | slow starters; disables liveness/readiness until it succeeds |
| **liveness** | "is the process wedged?" | container **restarted** | deadlock detection |
| **readiness** | "can it serve traffic right now?" | pod removed from **Service endpoints** (not restarted) | warmup, dependency down, overload |

## Rules of thumb
- Liveness: check only *this process*. Cheap. Never depend on other services.
- Readiness: may include dependencies the pod truly needs to serve.
- Startup: give slow apps a generous budget (`failureThreshold: 30`, `periodSeconds: 5` = 150s), then keep liveness tight.
- `initialDelaySeconds` is a fixed guess; `startupProbe` adapts to actual boot time.

## Knobs
`initialDelaySeconds`, `periodSeconds`, `timeoutSeconds`, `successThreshold`, `failureThreshold`.
Types: `httpGet`, `tcpSocket`, `exec`, `grpc`.

## Debugging
```bash
kubectl describe pod <p>               # Events show probe failures
kubectl get pod <p> -o jsonpath='{.status.containerStatuses[0].restartCount}'
kubectl logs <p> --previous
kubectl get endpointslices -l kubernetes.io/service-name=<svc>
```
