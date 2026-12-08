# Hints

## Task 1
**L1.** `kubectl describe pod slow-app -n lab07`: look at the probe line and at Events.
**L2.** The app needs ~45s. The liveness probe starts after 5s, probes every 5s and gives up after 2 failures: the container is killed at roughly 15s, every time.
**L3.** Add to the container:
```yaml
startupProbe:
  httpGet: {path: /healthz, port: 8080}
  periodSeconds: 3
  failureThreshold: 30     # up to 90 seconds to boot
```
Liveness and readiness don't run until it succeeds.
**L4.** Pod specs are immutable for probes: delete and re-apply the pod.

## Task 2
A failing readiness probe never restarts the container; it only changes the pod's Ready condition (and so the EndpointSlice).

## Task 3
**L1.** Look at the `livenessProbe` of `frontend`: it curls `dependency`.
**L2.** Move that exact check to `readinessProbe`; give `livenessProbe` something local (for example `httpGet` on `localhost` of the frontend itself, or `exec: [true]`-style minimal check).
