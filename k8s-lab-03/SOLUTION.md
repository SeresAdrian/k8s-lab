# Solution

## Task 1
`be-pod` BestEffort, `bu-pod` Burstable, `g-pod` Guaranteed. BestEffort dies first, then Burstable, Guaranteed last. Within a class the OOM score (higher memory use relative to the request) decides.

## Task 2
Reason `OOMKilled`, exit code 137 (128+9, SIGKILL from the kernel OOM killer). Fix: raise the limit above ~200Mi (see `solution/oom-fixed.yaml`).
Realistic fix in production: profile the app first. Wrong fix: raising limits forever hides a leak and wastes node capacity.

## Task 3
Not killed: exceeding a CPU limit only throttles. `nr_throttled` and `throttled_usec` keep growing. In production you see added latency and CPU-limited services that look "idle" in CPU graphs but slow. Many teams therefore set CPU requests but no CPU limits.

## Task 4
The scheduler: `0/4 nodes are available: Insufficient cpu`. The pod asks for 100 CPUs. Fix: request something realistic (see `solution/pending-fixed.yaml`).

## Task 5
Quota on cpu/memory means every pod must declare them, otherwise admission rejects it. A LimitRange (`solution/limitrange.yaml`) injects defaults, so the pod is admitted with those values.

## Interview answers
- Memory is incompressible (kill), CPU is compressible (throttle).
- Requests = limits gives Guaranteed QoS and predictable behaviour; good for latency-sensitive and GPU-adjacent workloads.
