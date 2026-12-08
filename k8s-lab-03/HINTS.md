# Hints

## Task 1
Guaranteed needs **both** cpu and memory with requests == limits in **every** container.

## Task 2: OOM
**L1.** `kubectl get pod oom -n lab03` shows `OOMKilled` or `CrashLoopBackOff`.
**L2.** `kubectl describe pod oom -n lab03`: find *Last State: Terminated* and its *Reason* and *Exit Code*.
**L3.** The program allocates about 200MB (look at the `dd bs=200M`). Compare to the memory limit in the YAML.
**L4.** Raising the limit works here. In production first find out *why* it needs the memory (leak vs normal working set) before blindly raising it.

## Task 3: throttling
`cpu.stat` contains `nr_periods`, `nr_throttled`, `throttled_usec`. Run the command, wait 10s, run again, compare.

## Task 4: Pending
`kubectl describe pod big -n lab03` -> Events -> `FailedScheduling`. The message lists how many nodes failed for which reason. Then check `kubectl describe node interview-labs-worker | grep -A8 Allocatable` to see how much CPU a node really has.

## Task 5: quota
- "must specify limits.cpu..." means the quota requires resource values on every pod.
- A LimitRange fills them in at admission time. `kubectl get pod nolimits -n lab03 -o yaml | grep -A8 resources` shows the injected values.
