# Solution

## Task 1
New RS scales 0->1 (surge). Once the new pod is Ready, old RS 3->2. Repeat until old=0, new=3. At no moment are fewer than 3 pods Ready because `maxUnavailable: 0`.

## Task 2
The app stays up: 3 old pods serve; the 1 surge pod is stuck pulling. `maxUnavailable: 0` + the surge pod never becoming Ready protects you. `rollout status --timeout=30s` returns exit code 1. `kubectl rollout undo` scales the previous RS back; the new RS scales to 0.
(Note: the broken revision is replaced by the "previous" one, so revision numbers keep increasing.)

## Task 3
The condition `Progressing` becomes `False / ProgressDeadlineExceeded`. No automatic rollback: CI should fail the pipeline on the exit code and run `kubectl rollout undo` (or use Argo Rollouts / Flagger for automated analysis).

## Task 4
The old pods are untouched because the new pods never become Ready, so the controller doesn't scale the old RS down. Probe fix: `path: /` (`solution/api-final.yaml`).

## Task 5 (typical observations)
| maxSurge | maxUnavailable | Result |
|---|---|---|
| 1 | 0 | one at a time, always >= 3 ready, needs capacity for +1 pod |
| 100% | 0 | all new pods start at once (needs 2x capacity), then old pods go; fastest and safe but capacity hungry |
| 0 | 1 | kills one old pod before starting a new one: no extra capacity, but you serve with 2/3 during the update |
| 25% / 25% | | default; rounding: surge rounds up, unavailable rounds down |

## Task 6
One new revision after `resume`, not one per change. Useful to batch several edits (image, env, resources) into a single rollout.

## Task 7
`revisionHistoryLimit` defaults to 10. Each old RS is kept (scaled to 0) so `undo` works. Zero means you cannot roll back; too high means object clutter.
