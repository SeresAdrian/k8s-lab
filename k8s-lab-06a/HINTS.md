# Hints

## Task 1
**L1.** Read the last line of the error message: it names two fields.
**L2.** The ReplicaSet's `selector` and the pod `template` labels must agree.
**L3.** Look for a one-letter typo in the template labels.

## Task 2
`kubectl describe rs web -n lab06a`: the Events list `SuccessfulCreate` and the `From` column names the component. Think about a loop that runs "count what exists, compare with what I want".

## Task 3
`kubectl get pods -n lab06a --sort-by=.metadata.creationTimestamp`. Compare ages before and after scaling down. For a stronger test make one pod not Ready first and then scale down by one.

## Task 4
**L1.** Run the `custom-columns` command in the task and look at the OWNER column of `stray`.
**L2.** `kubectl describe rs web -n lab06a`: look for a `Deleted pod: stray` event.
**L3.** The RS saw four pods matching `app=web` while wanting three. Which one has no controller yet?

## Task 5
After `--cascade=orphan` the OWNER column is `<none>`. When you re-apply, compare pod names: no new names means the RS adopted the old pods.

## Task 6
`kubectl get pod <name> -n lab06a -o jsonpath='{.metadata.ownerReferences}'` before and after relabelling. The pod is still `Running`, just not part of the set.

## Task 7
**L1.** `kubectl get rs canary -n lab06a -o yaml | grep -A4 selector`. What values does `In` accept?
**L2.** `web-debug` is one of the values. Which pods have no owner at the moment `canary` is created?
**L3.** To release a pod from an owner without killing it, delete the owner with `--cascade=orphan`.

## Task 8
Delete pods one at a time and wait for the replacement (`kubectl delete pod <name> -n lab06a`). Use `-l app=web` so you don't touch the quarantined `app=web-debug` pod.
