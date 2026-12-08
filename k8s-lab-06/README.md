# Lab 06: Deployments, rolling updates and rollbacks

**Interview topic:** rollout strategy, maxSurge/maxUnavailable, rollback, readiness gating, stuck rollouts
**Book:** ch. 9 "Deployments" (printed pp. 250-279)
**Time:** 60 minutes
**Namespace:** `lab06`

## Why this matters
"How do you roll out a new version so a bad build never takes the service down?" is a standard
question. You will do a good rollout, a bad one, and a "pods Running but not Ready" one.

## Setup
```bash
kubectl create namespace lab06
kubectl apply -f starter/api.yaml
kubectl rollout status deploy/api -n lab06
```

## Homework

### Task 1: A healthy rollout
1. Record why you are rolling: `kubectl annotate deploy/api -n lab06 kubernetes.io/change-cause="upgrade to 1.28"`.
2. Update the image: `kubectl set image deploy/api nginx=nginx:1.28 -n lab06` and watch `kubectl get rs,pods -n lab06 -w`.
3. Describe in `my-answers.md` what happened to the two ReplicaSets, step by step, given `maxSurge: 1, maxUnavailable: 0` and 3 replicas.

### Task 2: A bad rollout (troubleshooting)
1. Update to a tag that doesn't exist: `kubectl set image deploy/api nginx=nginx:1.28-doesnotexist -n lab06`.
2. Watch it. Answer: Is the app down? How many pods serve traffic? Which setting protects you?
3. `kubectl rollout status deploy/api -n lab06 --timeout=30s; echo exit=$?` What exit code do you get?
4. Roll back and confirm: `kubectl rollout undo deploy/api -n lab06`. Which revision are you on now?

### Task 3: Make failures detectable
By default a stuck rollout waits 600 seconds before it is marked failed. Set `progressDeadlineSeconds: 30`, re-run the bad update and observe the `Progressing` condition:
`kubectl get deploy api -n lab06 -o jsonpath='{.status.conditions[?(@.type=="Progressing")]}'`
Does Kubernetes roll back automatically? What should your CI/CD do with the non-zero exit code?

### Task 4: Pods Running but not Ready (troubleshooting)
Apply `starter/api-bad-readiness.yaml` as the update (it adds a readiness probe on the path `/healthz`).
1. The pods show `Running` but `0/1` READY and the rollout stalls. Why isn't the old version affected?
2. Find what the probe sees (`kubectl describe pod`, Events: `Readiness probe failed: HTTP probe failed with statuscode: 404`).
3. Fix the manifest so the probe passes (nginx serves `/` with 200) and re-apply. Keep a readiness probe.

### Task 5: Tune the speed
Compare these strategies by watching `kubectl get pods -w` during an update (use `kubectl rollout restart` as a trigger):
| maxSurge | maxUnavailable | What do you expect? |
|---|---|---|
| 1 | 0 | ? |
| 100% | 0 | ? |
| 0 | 1 | ? |
| 25% | 25% | ? |
Write your predictions and observations. Which one needs spare cluster capacity? Which one risks lower capacity during the update?

### Task 6: Pause and resume
`kubectl rollout pause deploy/api -n lab06`, change the image **and** a resource request, check that nothing rolled, then `kubectl rollout resume`. How many new revisions were created? Why is this useful?

### Task 7: History
`kubectl rollout history deploy/api -n lab06` and `--revision=2`. How many old ReplicaSets are kept (`revisionHistoryLimit`) and why do you want that number low *and* not zero?

## Target state (what `verify.sh` checks)
- image `nginx:1.28`, 3 ready replicas
- `maxUnavailable: 0`
- a readiness probe, `progressDeadlineSeconds <= 120`
- at least 3 ReplicaSets in history

## Done when
```bash
./verify.sh
```

## Cleanup
```bash
kubectl delete namespace lab06
```

## Interview questions to rehearse aloud
- What does `maxUnavailable: 0` + readiness probe buy you? What does it cost?
- A rollout hangs at 2/3 updated. Walk me through the debugging.
- Does a Deployment roll back automatically on failure? What would you add to get canary or auto-rollback? (Argo Rollouts, Flagger, health checks in CI.)
- Rolling update vs recreate vs blue/green vs canary.
