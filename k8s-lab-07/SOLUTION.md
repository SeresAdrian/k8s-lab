# Solution

## Task 1
The liveness probe kills the container at ~15s but the app needs ~45s, so it restarts forever (`RESTARTS` climbs, never Ready). Fix: `solution/slow-app-fixed.yaml` adds a `startupProbe`.
`initialDelaySeconds: 60` would also work but is a fixed guess: it wastes time on fast boots and still breaks on slow ones. A startup probe starts liveness only after the app is actually up.

## Task 2
Readiness failure only removes the pod from endpoints; the container keeps running (restart count 0). A failing liveness probe would restart the container.

## Task 3
When the dependency dies, every frontend fails liveness and restarts together: caches are lost, startup load spikes, and when the dependency returns the frontends are still restarting. A dependency problem becomes a full outage with a slow recovery.
Fix: `solution/cascade-fixed.yaml`: liveness checks only the local process; readiness checks the dependency, so frontends just stop receiving traffic and recover instantly.

## Task 4 (model answers)
- Startup: "has it booted?" Failure restarts. Bad: none at all for slow apps.
- Liveness: "is it wedged?" Failure restarts. Bad: checking a database or another service.
- Readiness: "can it serve now?" Failure removes endpoints. Bad: always returning 200.

## Interview: model server with 3-minute weight load
`startupProbe` with `failureThreshold: 40, periodSeconds: 5` (200s), readiness that returns 200 only after weights are loaded, a light liveness endpoint, and a `terminationGracePeriodSeconds` long enough for in-flight inference.
