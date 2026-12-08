#!/usr/bin/env bash
cd "$(dirname "$0")"; source ../_shared/lib.sh
NS=lab03
q() { kubectl get pod "$1" -n $NS -o jsonpath='{.status.qosClass}' 2>/dev/null; }
echo "Lab 03 verification"
eq "be-pod is BestEffort" "No requests or limits at all" BestEffort "$(q be-pod)"
eq "bu-pod is Burstable" "Requests only" Burstable "$(q bu-pod)"
eq "g-pod is Guaranteed" "requests == limits for cpu AND memory" Guaranteed "$(q g-pod)"
eq "pod oom is Running" "Raise the memory limit above ~200Mi and re-create the pod" Running "$(kubectl get pod oom -n $NS -o jsonpath='{.status.phase}' 2>/dev/null)"
eq "pod oom has 0 restarts" "It was probably OOMKilled before you fixed it; delete and re-apply" 0 "$(kubectl get pod oom -n $NS -o jsonpath='{.status.containerStatuses[0].restartCount}' 2>/dev/null)"
eq "pod big is Running" "Request a realistic cpu amount (events say 'Insufficient cpu')" Running "$(kubectl get pod big -n $NS -o jsonpath='{.status.phase}' 2>/dev/null)"
check "ResourceQuota team-quota exists" "kubectl apply -f starter/quota.yaml" kubectl get quota team-quota -n $NS
eq "LimitRange default cpu limit is 200m" "Task 5 step 2" 200m "$(kubectl get limitrange defaults -n $NS -o jsonpath='{.spec.limits[0].default.cpu}' 2>/dev/null)"
eq "pod nolimits has an injected memory limit" "kubectl run nolimits --image=nginx:1.27 -n lab03 (after the LimitRange exists)" 128Mi "$(kubectl get pod nolimits -n $NS -o jsonpath='{.spec.containers[0].resources.limits.memory}' 2>/dev/null)"
check "my-answers.md has no TODO left" "Replace every TODO with your own words" bash -c '! grep -q TODO my-answers.md'
summary
