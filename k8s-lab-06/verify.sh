#!/usr/bin/env bash
cd "$(dirname "$0")"; source ../_shared/lib.sh
NS=lab06
d() { kubectl get deploy api -n $NS -o jsonpath="$1" 2>/dev/null; }
echo "Lab 06 verification"
eq "image is nginx:1.28" "kubectl set image deploy/api nginx=nginx:1.28 -n lab06" nginx:1.28 "$(d '{.spec.template.spec.containers[0].image}')"
eq "3 ready replicas" "kubectl rollout status deploy/api -n lab06" 3 "$(d '{.status.readyReplicas}')"
eq "maxUnavailable is 0" "strategy.rollingUpdate.maxUnavailable: 0" 0 "$(d '{.spec.strategy.rollingUpdate.maxUnavailable}')"
check "has a readiness probe" "Add readinessProbe (path /) to the container" test -n "$(d '{.spec.template.spec.containers[0].readinessProbe}')"
PD=$(d '{.spec.progressDeadlineSeconds}'); check "progressDeadlineSeconds <= 120 (is ${PD:-unset})" "spec.progressDeadlineSeconds: 60" test "${PD:-9999}" -le 120
RS=$(kubectl get rs -n $NS -l app=api --no-headers 2>/dev/null | wc -l | tr -d ' '); check "at least 3 ReplicaSets in history (found $RS)" "Do tasks 1 and 2 (good update, bad update, undo)" test "$RS" -ge 3
check "my-answers.md has no TODO left" "Replace every TODO with your own words" bash -c '! grep -q TODO my-answers.md'
summary
