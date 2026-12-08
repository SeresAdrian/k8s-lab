# Lab 04: Scheduling a GPU node pool (taints, tolerations, affinity, spread)

**Interview topic:** taints/tolerations, node affinity, extended resources (GPUs), topology spread
**Book:** ch. 16 "Advanced scheduling" (printed pp. 457-476) and 14.1.4 custom resources (p. 411)
**Time:** 75 minutes
**Namespace:** `lab04`

## Why this matters
"Design the scheduling for a cluster with CPU nodes, GPU nodes and spot nodes shared by teams."
You will simulate a GPU pool on kind: **worker3 is your "GPU node"** with a fake `example.com/gpu`
resource. On AKS the same pieces are a tainted node pool plus the NVIDIA device plugin.

## Setup
```bash
kubectl create namespace lab04
```

## Homework

### Task 1: Build the "GPU pool"
On node `interview-labs-worker3`:
1. Add the label `pool=gpu`.
2. Add the taint `sku=gpu:NoSchedule`.
3. Advertise 2 fake GPUs. Extended resources are added by patching the node **status**:
   ```bash
   kubectl patch node interview-labs-worker3 --subresource=status --type=json \
     -p '[{"op":"add","path":"/status/capacity/example.com~1gpu","value":"2"}]'
   ```
   (`~1` is how JSON Patch writes `/` inside a key.) Check: `kubectl describe node interview-labs-worker3 | grep -A12 Allocatable`.

### Task 2: Keep general workloads off the GPU node
`kubectl apply -f starter/general.yaml` (4 replicas). Show that **no** pod landed on worker3: `kubectl get pods -n lab04 -o wide`. Explain *why* without looking at the pods (what does the scheduler check?).

### Task 3: Make inference land on the GPU node (troubleshooting)
`kubectl apply -f starter/inference.yaml` (2 replicas, each requests 1 GPU).
1. The pods are Pending. Read the scheduler's message. It names **two** different problems. What are they?
2. Edit `starter/inference.yaml` so both replicas run on worker3. Use a **toleration** and either a `nodeSelector` or **node affinity** on `pool=gpu`.
3. Why do you need *both* the taint/toleration *and* the selector/affinity? What does each one do on its own? (Write it in `my-answers.md`.)

### Task 4: Run out of GPUs
Scale `inference` to 3 replicas. What happens to the third pod and what exactly does the event say? Scale back to 2.

### Task 5: Spread pods across zones (troubleshooting)
`kubectl apply -f starter/spread.yaml` runs 3 replicas with a `topologySpreadConstraint` over `topology.kubernetes.io/zone`, `maxSkew: 1`, `whenUnsatisfiable: DoNotSchedule`.
1. One pod is Pending even though the workers have plenty of capacity. Why? (Remember zone-c *is* the GPU node.)
2. Fix it **without** removing the taint and **without** changing the spread rule's intent. (Hint: look at `nodeTaintsPolicy` in `kubectl explain pod.spec.topologySpreadConstraints`.)
3. Compare `topologySpreadConstraints` with `podAntiAffinity`. When would you pick each?

### Task 6: Design question (write in `my-answers.md`)
Three teams share a cluster with CPU nodes, on-demand GPU nodes and spot GPU nodes (cheap, can be evicted). List the taints, labels, tolerations, priority classes and namespace quotas you would set so that
- only GPU workloads use GPU nodes,
- training jobs use spot, inference never does,
- one team cannot use all the GPUs.

## Done when
```bash
./verify.sh
```

## Cleanup
```bash
kubectl delete namespace lab04
kubectl taint node interview-labs-worker3 sku=gpu:NoSchedule-
kubectl label node interview-labs-worker3 pool-
kubectl patch node interview-labs-worker3 --subresource=status --type=json \
  -p '[{"op":"remove","path":"/status/capacity/example.com~1gpu"}]'
```
(Other labs expect worker3 to be a normal node, so do this cleanup!)

## Interview questions to rehearse aloud
- Taint vs node affinity: what does each do and why do GPU pools use both?
- What are the three taint effects?
- How does a pod get a GPU in Kubernetes? What does the device plugin do?
- A pod has `nodeSelector` for GPU nodes but stays Pending. List causes.
