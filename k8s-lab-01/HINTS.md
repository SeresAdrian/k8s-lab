# Hints (open one level at a time)

## Task 4: the `broken` pod

**Level 1.** What does `kubectl get pod broken -n lab01` say in the STATUS column?

**Level 2.** Run `kubectl describe pod broken -n lab01` and read the **Events** section at the bottom. Read the image name in the error very carefully, letter by letter.

**Level 3.** The status tells you it cannot get the image. The event shows the registry answered "not found". Compare the image name to the one used in `web-pod.yaml`.

**Level 4 (nearly the answer).** Pod specs are mostly immutable. You can change `image` on a running pod, but it is cleaner to delete and re-apply the corrected file.

## Task 1: static pods
Static pods have the node name appended to their name (`etcd-interview-labs-control-plane`). Look at the folder listed in the `docker exec` command.

## Task 6: contexts
A context is just a (cluster, user, namespace) triple. `kubectl config view` shows the cluster and user names to reuse.
