# Lab 07: Liveness, readiness and startup probes

**Interview topic:** the three probes, restart loops, traffic gating, the "dependency in liveness" anti-pattern
**Book:** ch. 4.1 liveness probes (printed pp. 85-90) and 5.5 readiness probes (pp. 149-154); startup probes were added after the book
**Time:** 60 minutes
**Namespace:** `lab07`

## Why this matters
Misconfigured probes cause real outages: slow apps killed during startup, and fleets restarting
because a *dependency* is down. Interviewers love "why is it dangerous to put a dependency check
in a liveness probe?"

## Setup
```bash
kubectl create namespace lab07
```

## Homework

### Task 1: The app that never finishes starting (troubleshooting)
`starter/slow-app.yaml` runs an app that needs ~45 seconds to start and has an aggressive liveness probe.
```bash
kubectl apply -f starter/slow-app.yaml
kubectl get pod slow-app -n lab07 -w
```
1. Watch for 2 minutes. What do you see in `RESTARTS` and why does the app never become Ready?
2. Find the proof in `kubectl describe pod slow-app -n lab07` (Events: `Liveness probe failed ... Container ... failed liveness probe, will be restarted`).
3. Fix it with a **startupProbe** (not by just inflating `initialDelaySeconds`; explain the difference in `my-answers.md`). Re-create the pod and confirm it reaches `1/1 Running` with `RESTARTS 0`.

### Task 2: Readiness gates traffic, not restarts
`starter/gated.yaml` creates pod `gated` with a readiness probe that checks `/tmp/ready`, plus a Service `gated`.
1. `kubectl get pod gated -n lab07` shows `0/1`. `kubectl get endpointslices -n lab07` shows no endpoints. Why is the pod still `Running` and not restarted?
2. Make it ready: `kubectl exec -n lab07 gated -- touch /tmp/ready`. Watch the endpoint appear.
3. Remove the file again and watch it disappear. The pod's restart count must stay 0. Compare with what a failing *liveness* probe does.

### Task 3: The cascade (the classic anti-pattern)
`starter/cascade.yaml` creates a `dependency` Deployment+Service (nginx) and a `frontend` Deployment (3 replicas) whose **liveness** probe calls the dependency.
1. Confirm all frontends are Ready.
2. Simulate a dependency outage: `kubectl scale deploy dependency -n lab07 --replicas=0`.
3. Watch `kubectl get pods -n lab07 -w`. What happens to the frontends? Why is this *worse* than the outage itself? (Think: restart storms, lost caches, slower recovery.)
4. Fix `frontend`: liveness must only check the process itself; the dependency check belongs in **readiness**. Re-apply, break the dependency again and confirm frontends stay running (just NotReady) and don't restart.
5. Scale `dependency` back to 1 and watch the frontends recover.

### Task 4: Write the rules (my-answers.md)
Fill in a short rule of thumb for each probe: what it checks, what Kubernetes does on failure, what a bad choice looks like.

## Done when
```bash
./verify.sh
```

## Cleanup
```bash
kubectl delete namespace lab07
```

## Interview questions to rehearse aloud
- Difference between liveness, readiness and startup probes?
- Why is a dependency check in a liveness probe dangerous?
- A model server takes 3 minutes to load weights. How do you configure probes?
- What happens to in-flight requests when a pod turns NotReady?
- exec vs httpGet vs tcpSocket vs grpc probes: when each?
