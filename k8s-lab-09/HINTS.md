# Hints

## Task 1
**L1.** `kubectl describe hpa burner -n lab09`: look at Conditions for `ScalingActive False`.
**L2.** The message mentions `missing request for cpu`.
**L3.** Add `resources.requests.cpu: 100m` to the container in `starter/burner.yaml` and re-apply. The HPA then divides measured usage by that request.
**L4.** If `kubectl top` says "Metrics API not available", wait a minute after installing metrics-server, and check `kubectl -n kube-system logs deploy/metrics-server`.

## Task 2
A busy-loop uses ~1 core per pod: 1000m / 100m request = 1000% utilisation vs a 50% target. The formula wants a huge number of replicas, but `maxReplicas` caps it, and the scale-up policy limits how fast it grows.

## Task 3
`behavior` sits under `spec` of the HPA, next to `metrics`. The scale-down window is a *stabilisation* period, not a delay per step.

## Task 4
PDB spec: `minAvailable: 2` and `selector.matchLabels: {app: burner}`. `kubectl get pdb -n lab09` shows ALLOWED DISRUPTIONS.
