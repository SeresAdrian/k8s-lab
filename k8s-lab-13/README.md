# Lab 13: Graceful shutdown (SIGTERM, preStop, terminationGracePeriodSeconds)

**Interview topic:** pod termination sequence, PID 1 and signals, preStop hooks, grace period misconfiguration, dropped requests during deploys
**Book:** ch. 17.2 "Understanding the pod's lifecycle" and 17.3 "Ensuring all client requests are handled properly" (printed pp. 479-497)
**Time:** 45 minutes
**Namespace:** `lab13`

## Why this matters
"We drop a few requests on every deployment even though readiness probes pass." The answer is
the termination sequence. You will measure it, break it, and fix it.

## The sequence to know (write it from memory when you finish)
1. Pod is marked Terminating. It is removed from Service endpoints **at the same time** the next steps start (not before).
2. `preStop` hook runs (if any).
3. The container gets **SIGTERM**.
4. After `terminationGracePeriodSeconds` (default 30s, counted from step 1) it gets **SIGKILL**.

## Setup
```bash
kubectl create namespace lab13
```

## Homework

### Task 1: The pod that takes 30 seconds to die
```bash
kubectl apply -f starter/no-trap.yaml
kubectl wait --for=condition=Ready pod/no-trap -n lab13
time kubectl delete pod no-trap -n lab13
```
1. How long did the delete take? Why? (Its main process is a shell running `sleep`. A process running as **PID 1** gets no default signal handling: SIGTERM is ignored unless the program installs a handler.)
2. What exit code does such a container end with? (Hint: SIGKILL is signal 9; shells report 128+9.)

### Task 2: A process that handles SIGTERM
```bash
kubectl apply -f starter/trap.yaml
kubectl logs -n lab13 trap -f          # leave this running in a second terminal
time kubectl delete pod trap -n lab13
```
1. How long now? What did the logs print?
2. Why does the script use `while true; do sleep 1; done` and not `sleep 3600`? (A shell only runs its trap handler *between* foreground commands.)
3. Which three things should a real application do on SIGTERM? (Stop accepting new connections / fail readiness, finish in-flight requests, flush and close resources.)

### Task 3: The grace period that is too short (troubleshooting)
```bash
kubectl apply -f starter/bad-grace.yaml
kubectl wait --for=condition=Ready pod/bad-grace -n lab13
kubectl logs -n lab13 bad-grace -f     # second terminal
time kubectl delete pod bad-grace -n lab13
```
The app has a 15-second `preStop` hook and a SIGTERM handler whose cleanup takes about 5 seconds (it prints `cleanup done` at the end). The grace period is 10 seconds.
1. Watch the logs while the delete runs. Is `cleanup done` ever printed? How long did the delete take? (Output of a `preStop` hook is not shown in container logs; use the delete timing and the timestamps your app prints.)
2. Why? The grace period covers `preStop` **and** shutdown and starts when the pod becomes Terminating. When it expires during `preStop`, Kubernetes still sends SIGTERM but allows only a short extra window (about 2 seconds) before SIGKILL, which is less than the cleanup needs.
3. Fix it in `starter/bad-grace.yaml` and prove `cleanup done` now appears.

### Task 4: Make a Deployment shut down well
`starter/graceful.yaml` is a Deployment whose app ignores SIGTERM and has no `preStop`.
1. Add a SIGTERM handler like in Task 2 and a `preStop` hook with `sleep 3` (this gives kube-proxy/ingress time to stop sending new connections before the process begins shutting down).
2. Target: deleting one of its pods completes in **under 10 seconds**, with a `preStop` hook present and `terminationGracePeriodSeconds` of at least 15.

### Task 5 (stretch): Why the sleep in `preStop`?
Endpoint removal and SIGTERM race: the pod is told to stop at the same moment other components are told to stop sending it traffic, and that news propagates asynchronously (EndpointSlice -> kube-proxy / ingress controller). Connections that arrive in that window hit a process that is already shutting down.
Run a client loop during `kubectl rollout restart deploy/graceful` and count failures:
```bash
kubectl run client -n lab13 --image=busybox:1.36 --restart=Never --command -- sh -c 'while true; do wget -q -T 1 -O /dev/null http://graceful || echo FAIL $(date +%T); sleep 0.2; done'
```
On a small local cluster you may see **zero** failures, because propagation is fast; the window grows with cluster size and slow ingress controllers. Explain in `my-answers.md` what the `preStop` sleep protects against and when you would use 5-15 seconds.

## Done when
```bash
./verify.sh
```

## Cleanup
```bash
kubectl delete namespace lab13
```

## Interview questions to rehearse aloud
- Walk through what happens from `kubectl delete pod` to the container being gone.
- Why can a container ignore SIGTERM? What is special about PID 1?
- Pods are dropping requests during rollouts. What do you check and change?
- `terminationGracePeriodSeconds` is 30 but the app needs 2 minutes to drain. What do you set and what else must agree with it?
- For an LLM inference pod with long streaming responses, how do you shut down gracefully?
