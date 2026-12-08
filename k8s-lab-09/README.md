# Lab 09: Autoscaling (HPA, and thinking about VPA / Cluster Autoscaler / KEDA)

**Interview topic:** how the HPA computes replicas, why requests are mandatory, scale-down behavior, what to scale on for inference
**Book:** ch. 15 "Automatic scaling of pods and cluster nodes" (printed pp. 437-456)
**Time:** 60 minutes
**Namespace:** `lab09`

## Why this matters
"Your inference service is slow under load but CPU is low. How do you autoscale it?" You will first
make a CPU HPA work (and break it on purpose), then design what you would use instead for GPU/LLM workloads.

## Setup
```bash
kubectl create namespace lab09
./install-metrics-server.sh        # metrics-server, patched for kind
```
(The book uses Heapster for metrics. It is long gone; metrics-server replaced it.)

## Homework

### Task 1: HPA that can't compute (troubleshooting)
```bash
kubectl apply -f starter/burner.yaml -f starter/hpa.yaml
kubectl get hpa -n lab09 -w
```
1. TARGETS shows `<unknown>/50%`. Find the reason in `kubectl describe hpa burner -n lab09` (Conditions/Events).
2. Fix the **Deployment** (not the HPA). Why does the HPA *require* CPU requests? (Utilization is a percentage of what?)
3. Wait for TARGETS to show a real number (~1-2 minutes).

### Task 2: Make it scale
The `burner` pods run a busy loop only when `MODE=burn`:
```bash
kubectl set env deploy/burner -n lab09 MODE=burn
kubectl get hpa,pods -n lab09 -w
```
1. How many replicas does it reach and how fast? Compute by hand: `desired = ceil(currentReplicas x currentUtilization / target)`. Does the observed number match? 
2. Why isn't it going straight to `maxReplicas` after one step (look at the HPA `behavior` defaults: scale-up policies and the sync period of 15s)?

### Task 3: Scale down (and why it's slow)
`kubectl set env deploy/burner -n lab09 MODE=idle`
1. Watch. By default the HPA waits **5 minutes** (`stabilizationWindowSeconds: 300`) before scaling down. Why does that default exist (flapping)?
2. Add `behavior.scaleDown.stabilizationWindowSeconds: 30` to the HPA (see `solution/hpa-fixed.yaml` only after trying) and confirm the faster scale-down.

### Task 4: Protect availability during scale-down and upgrades
Create a PodDisruptionBudget `burner-pdb` with `minAvailable: 2` for `app=burner`. What does a PDB protect against, and what does it *not* protect against (hint: involuntary disruptions)?

### Task 5: Design (my-answers.md)
Your LLM inference service on AKS has GPU nodes. CPU is near zero because the GPU does the work. Describe:
1. which metric you'd scale pods on (concurrency, queue depth, GPU utilisation, tokens/s), and which tool exposes it to the HPA (custom metrics adapter, **KEDA**),
2. how nodes scale (cluster autoscaler / node auto-provisioning; what happens when a new GPU node takes minutes to join),
3. what makes scale-to-zero hard for large models (image pull, weight load, probes), and how you'd mitigate.

## Target state (checked by `verify.sh`)
- metrics-server works (`kubectl top nodes`)
- `burner` has a CPU request; HPA reports a numeric utilisation
- HPA: CPU target 50%, `maxReplicas >= 3`, `scaleDown.stabilizationWindowSeconds <= 120`
- PDB `burner-pdb` exists

## Done when
```bash
./verify.sh
```

## Cleanup
```bash
kubectl delete namespace lab09
# optional: remove metrics-server again
kubectl delete -f https://github.com/kubernetes-sigs/metrics-server/releases/latest/download/components.yaml
```

## Interview questions to rehearse aloud
- Write the HPA formula. What happens if pods have no CPU requests?
- HPA vs VPA vs Cluster Autoscaler vs KEDA: what does each scale?
- Why do HPA and the Cluster Autoscaler work in a chain?
- Why is CPU often a bad signal for inference services?
