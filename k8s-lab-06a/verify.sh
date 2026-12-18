#!/usr/bin/env bash
cd "$(dirname "$0")"; source ../_shared/lib.sh
NS=lab06a
r() { kubectl get rs web -n $NS -o jsonpath="$1" 2>/dev/null; }
echo "Lab 06a verification"
eq "ReplicaSet web wants 3 replicas" "Tasks 1 and 3: fix the manifest, apply it, scale back to 3" 3 "$(r '{.spec.replicas}')"
eq "3 ready replicas" "kubectl get rs,pods -n lab06a; wait for Ready" 3 "$(r '{.status.readyReplicas}')"
eq "pod template image is nginx:1.28" "Task 8: kubectl set image rs/web nginx=nginx:1.28 -n lab06a" nginx:1.28 "$(r '{.spec.template.spec.containers[0].image}')"
IMGS=$(kubectl get pods -n $NS -l app=web -o jsonpath='{range .items[*]}{.spec.containers[0].image}{"\n"}{end}' 2>/dev/null | sort -u | tr '\n' ' ')
eq "every pod of the ReplicaSet runs nginx:1.28" "Existing pods keep their old template: delete them so the RS recreates them (Task 8)" "nginx:1.28 " "$IMGS"
OWN=$(kubectl get pods -n $NS -l app=web -o jsonpath='{range .items[*]}{.metadata.ownerReferences[0].name}{"\n"}{end}' 2>/dev/null | sort -u | tr '\n' ' ')
eq "all those pods are owned by ReplicaSet web" "Task 4 and 5: something else owns or adopted a pod" "web " "$OWN"
NRS=$(kubectl get rs -n $NS --no-headers 2>/dev/null | wc -l | tr -d ' ')
eq "only one ReplicaSet is left in the namespace" "Task 7: delete the colleague's canary RS (release its pod first)" 1 "$NRS"
DBG=$(kubectl get pods -n $NS -l app=web-debug -o name 2>/dev/null | wc -l | tr -d ' ')
eq "one quarantined pod labelled app=web-debug exists" "Task 6: relabel one pod with app=web-debug" 1 "$DBG"
check "the quarantined pod has no owner (nobody will delete it)" "Task 7: delete canary with --cascade=orphan, not plain delete" \
  bash -c '[ -z "$(kubectl get pods -n lab06a -l app=web-debug -o jsonpath="{.items[0].metadata.ownerReferences}")" ]'
check "the quarantined pod is still Running" "kubectl get pods -n lab06a -l app=web-debug" \
  bash -c '[ "$(kubectl get pods -n lab06a -l app=web-debug -o jsonpath="{.items[0].status.phase}")" = Running ]'
check "my-answers.md has no TODO left" "Replace every TODO with your own words" bash -c '! grep -q TODO my-answers.md'
summary
