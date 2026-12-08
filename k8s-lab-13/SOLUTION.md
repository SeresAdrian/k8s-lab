# Solution

## Task 1
About 30 seconds: SIGTERM is ignored by a PID 1 shell with no trap, so the kubelet waits the full grace period then sends SIGKILL. Exit code 137 (128 + 9).

## Task 2
About 1-2 seconds; logs show the "SIGTERM received" line. A `sleep 3600` in the foreground would delay the trap until the sleep ended, hence the short-sleep loop. Real apps: stop accepting new connections / fail readiness, finish in-flight requests, flush and close resources.

## Task 3
The delete takes about 12-13 seconds: the 10s grace period expires during the 15s `preStop`, then SIGTERM is delivered with only about 2 more seconds, so the handler prints `SIGTERM received` but is SIGKILLed during its 5s cleanup: `cleanup done` is never printed. Fix: raise `terminationGracePeriodSeconds` above preStop + cleanup (`solution/bad-grace-fixed.yaml`, 30s). Now the delete takes about 20s (15s preStop + 5s cleanup) and `cleanup done` appears.

## Task 4
`solution/graceful-fixed.yaml`. Delete time is roughly preStop (3s) plus the handler's quick exit.

## Task 5 (model answer)
Endpoint removal and the termination signal race. The preStop sleep keeps the process fully serving for a few seconds while kube-proxy/ingress learn the pod is going away, so late-arriving connections still succeed. Use 5-15s depending on how slowly your ingress/service mesh updates; always keep grace period > preStop + drain time.

## Interview answers
- **Budget rule:** grace period >= preStop + drain/cleanup time (plus margin).
- **Sequence:** Terminating + endpoint removal (parallel) -> preStop -> SIGTERM -> wait up to grace period -> SIGKILL.
- **Why ignore SIGTERM:** PID 1 has no default handlers; wrapper shells swallow signals. Fix with exec form, `exec` in entrypoints, or tini.
- **Long streaming inference:** fail readiness, reject new requests, let active streams finish, set grace period above the max stream duration, add PDBs so not all replicas drain at once.
