# Lab 03: Resource requests, limits and QoS

**Interview topic:** requests vs limits, OOMKilled vs throttling, QoS classes, LimitRange, ResourceQuota
**Book:** ch. 14 "Managing pods' computational resources" (printed pp. 404-435)
**Time:** 60 minutes
**Namespace:** `lab03`

## Why this matters
"A pod keeps restarting / is Pending / is slow. Walk me through it." Most answers hinge on
requests and limits. You will trigger each failure mode on purpose and learn to recognise it.

## Setup
```bash
kubectl create namespace lab03
```

## Homework

### Task 1: The three QoS classes
Create three pods in `lab03` (image `nginx:1.27`) and read `.status.qosClass` for each:
| Pod name | What you configure | Expected class |
|---|---|---|
| `be-pod` | no requests, no limits | ? |
| `bu-pod` | requests only (cpu 100m, memory 64Mi) | ? |
| `g-pod` | requests **equal to** limits for cpu and memory | ? |

Command: `kubectl get pod -n lab03 -o custom-columns=NAME:.metadata.name,QOS:.status.qosClass`
Then answer in `my-answers.md`: which gets killed first when the node runs out of memory? What decides ties within a class?

### Task 2: OOMKilled (troubleshooting)
```bash
kubectl apply -f starter/oom.yaml
kubectl get pod oom -n lab03 -w
```
1. What is the STATUS, the exit code and the reason? (`kubectl describe pod oom -n lab03`, look at *Last State*)
2. Fix it so the pod stays `Running` with `RESTARTS 0`. (You may change the limit or the program; which is the realistic fix in production, and when is it the wrong fix?)

### Task 3: CPU throttling (the invisible failure)
```bash
kubectl apply -f starter/cpu-hog.yaml
```
1. The pod has a CPU limit of 100m but wants a whole core. Does it get killed? Why not?
2. Prove throttling happens by reading the cgroup counters twice, 10 seconds apart:
   `kubectl exec -n lab03 cpu-hog -- cat /sys/fs/cgroup/cpu.stat`
   Which field increases (`nr_throttled`, `throttled_usec`)?
3. Write one sentence: how would a user *see* throttling in production? (latency, not restarts)

### Task 4: Pending pod (troubleshooting)
```bash
kubectl apply -f starter/pending.yaml
```
1. Why is `big` Pending? Which component says so and where do you read it?
2. Fix it so it runs. Note: do **not** just delete the request; pick a realistic number.

### Task 5: Guardrails with LimitRange and ResourceQuota
1. Apply `starter/quota.yaml` (a ResourceQuota only). Then try `kubectl run nolimits --image=nginx:1.27 -n lab03`.
   It will be rejected. Why? (Read the error.)
2. Write a `LimitRange` named `defaults` for the namespace that gives every container a default request of `cpu 50m / memory 32Mi` and a default limit of `cpu 200m / memory 128Mi`.
3. Retry `kubectl run nolimits ...`. It must succeed. Inspect the pod: where did its requests/limits come from?
4. Use `kubectl describe quota -n lab03` to see used vs hard.

### Stretch: CPU requests decide the *share* of spare CPU
Two busy pods on the same node with requests of 200m and 1000m split spare CPU roughly 1:5 (book section 14.1.3).
Try it with `nodeName` pinning both pods to the same worker and compare `usage_usec` in `/sys/fs/cgroup/cpu.stat` over time. (On kind the numbers are noisy because all nodes share your Docker VM's CPUs.)

## Done when
```bash
./verify.sh
```

## Cleanup
```bash
kubectl delete namespace lab03
```

## Interview questions to rehearse aloud
- Difference between a CPU limit and a memory limit when exceeded?
- Why is it often recommended to set memory requests = limits but *not* CPU limits? (Know both sides of this debate.)
- What QoS class does a pod get with requests = limits? What is it evicted last?
- How do GPUs fit in? (Hint: extended resources, limits only, integer values; lab 04.)
