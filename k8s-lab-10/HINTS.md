# Hints

## Task 2
**L1.** `can-i` says `no`. The question is why. Check the Role first, then the binding.
**L2.** `kubectl describe role pod-reader -n lab10`: which verbs? `kubectl get pods` uses `list`.
**L3.** `kubectl describe rolebinding reader-binding -n lab10`: compare the subject name with `kubectl get sa -n lab10`.
**L4.** Bug 1: the Role grants `get` but not `list`. Bug 2: the RoleBinding subject is named `readr`, not `reader`.

## Task 4
`kubectl create clusterrole node-viewer --verb=get,list,watch --resource=nodes` and `kubectl create clusterrolebinding reader-nodes --clusterrole=node-viewer --serviceaccount=lab10:reader`. Imperative commands are fine in an interview.

## Task 5
`automountServiceAccountToken: false` goes under the pod `spec`. Then `kubectl exec no-token -- ls /var/run/secrets/kubernetes.io/serviceaccount` fails.
