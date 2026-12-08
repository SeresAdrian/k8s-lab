# Hints

## Task 3
Under `replicas:` in the CRD schema add `minimum: 1`, `maximum: 10`, `default: 1`. After re-applying, `kubectl apply --dry-run=server -f <cr-with-50>` is a quick way to test without creating anything.

## Task 4
**TODO 1.** `replicas=$(kubectl get modelserver "$name" -n "$NS" -o jsonpath='{.spec.replicas}')`
**TODO 2.** Under the Deployment `metadata`:
```yaml
ownerReferences:
  - apiVersion: ai.example.com/v1
    kind: ModelServer
    name: $name
    uid: $uid
    controller: true
    blockOwnerDeletion: true
```
You need the CR's `uid` (`.metadata.uid`): read it the same way as `replicas`.
**TODO 3.** `kubectl patch modelserver "$name" -n "$NS" --subresource=status --type=merge -p "{\"status\":{\"readyReplicas\":${ready:-0}}}"`
If `kubectl apply` complains about the heredoc, check that your `$variables` expand: the heredoc delimiter must **not** be quoted (`<<EOF`, not `<<'EOF'`).

## Task 5
The controller compares *desired* (CR) with *actual* (Deployment) on every pass. It doesn't care how the difference arose.

## Task 6
Look at `kubectl get deploy ms-demo -n lab14 -o jsonpath='{.metadata.ownerReferences}'`. The garbage collector (part of kube-controller-manager) deletes dependents of a deleted owner.
