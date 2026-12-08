# Notes: termination

```
delete / rollout / scale-down / node drain
    -> pod gets deletionTimestamp (Terminating), grace period clock starts
    -> in parallel: endpoints controller removes the pod from EndpointSlices
    -> kubelet runs preStop (blocking), then sends SIGTERM to PID 1 of each container
    -> after terminationGracePeriodSeconds: SIGKILL
```

## Rules
- The grace period budget covers **preStop + shutdown**. If preStop takes 15s and the grace period is 10s, SIGTERM is sent only when the budget is already spent, with just a short extra window (about 2s); slower cleanup is SIGKILLed (exit 137).
- Signals go to **PID 1 only**. A shell script wrapper that doesn't forward signals swallows them. Use `exec my-app` in entrypoint scripts, an init like `tini`, or `shareProcessNamespace`.
- Shell form `CMD my-app args` in a Dockerfile runs under `/bin/sh -c` (PID 1 = shell); exec form `CMD ["my-app", "args"]` makes your app PID 1.
- `STOPSIGNAL` in the image can change SIGTERM to another signal (nginx uses SIGQUIT for graceful stop).

## What a good shutdown does
1. Fail readiness (or just rely on endpoint removal), stop accepting new work.
2. Finish in-flight requests (bounded by the grace period).
3. Close connections, flush buffers, release locks, checkpoint.

## preStop sleep trick
`lifecycle.preStop.exec.command: ["sleep","5"]` delays SIGTERM so load balancers/kube-proxy catch up. Cheap and widely used. (Newer Kubernetes also has a native `sleep` lifecycle handler.)

## Tuning
- `terminationGracePeriodSeconds` >= longest in-flight request + preStop.
- PodDisruptionBudgets protect against too many pods terminating at once during drains.
- For long-running inference/streaming: drain by refusing new requests, wait for active streams, and size the grace period accordingly.

## Commands
```bash
time kubectl delete pod <p>
kubectl logs <p> -f
kubectl get pod <p> -o jsonpath='{.spec.terminationGracePeriodSeconds}'
kubectl delete pod <p> --grace-period=0 --force     # skips the clean shutdown: avoid in production
```
