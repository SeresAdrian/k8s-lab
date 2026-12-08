# Hints

## Task 1
With 3 replicas, surge 1, unavailable 0: a 4th pod (new RS) starts first; only when it's Ready does the old RS scale 3->2, and so on.

## Task 2
- `kubectl get pods -n lab06`: new pod in `ErrImagePull`/`ImagePullBackOff`, old pods still `Running`.
- `kubectl rollout status` blocks; with `--timeout` it exits 1.
- `kubectl describe deploy api -n lab06` shows two ReplicaSets, one at 3 and one at 1.

## Task 3
`progressDeadlineSeconds` goes under `spec` (same level as `replicas`). The condition becomes `Progressing=False, reason=ProgressDeadlineExceeded`. Nothing rolls back.

## Task 4
**L1.** `kubectl describe pod <new pod> -n lab06` -> Events -> `Readiness probe failed`.
**L2.** The probe path in the manifest is `/healthz`. Does nginx serve that path?
**L3.** Change the path to `/` (or add a real health endpoint in your app).

## Task 6
Paused deployments accumulate changes without rolling; resuming triggers a single rollout (one new revision).
