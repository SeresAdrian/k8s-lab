#!/usr/bin/env bash
cd "$(dirname "$0")"; source ../_shared/lib.sh
NS=lab04; N=interview-labs-worker3
echo "Lab 04 verification"
eq "worker3 labelled pool=gpu" "kubectl label node $N pool=gpu" gpu "$(kubectl get node $N -o jsonpath='{.metadata.labels.pool}' 2>/dev/null)"
eq "worker3 tainted sku=gpu:NoSchedule" "kubectl taint node $N sku=gpu:NoSchedule" "sku=gpu:NoSchedule" "$(kubectl get node $N -o jsonpath='{.spec.taints[?(@.key=="sku")].key}={.spec.taints[?(@.key=="sku")].value}:{.spec.taints[?(@.key=="sku")].effect}' 2>/dev/null)"
eq "worker3 advertises 2 GPUs" "Task 1 step 3: patch node status capacity" 2 "$(kubectl get node $N -o jsonpath='{.status.allocatable.example\.com/gpu}' 2>/dev/null)"
eq "general pods: none on worker3" "General pods have no toleration, so the taint should keep them away" 0 "$(kubectl get pods -n $NS -l app=general -o jsonpath='{.items[*].spec.nodeName}' 2>/dev/null | tr ' ' '\n' | grep -c worker3)"
eq "general: 4 pods running" "kubectl apply -f starter/general.yaml" 4 "$(kubectl get deploy general -n $NS -o jsonpath='{.status.readyReplicas}' 2>/dev/null)"
eq "inference: 2 ready replicas" "Add a toleration and a nodeSelector/affinity to inference" 2 "$(kubectl get deploy inference -n $NS -o jsonpath='{.status.readyReplicas}' 2>/dev/null)"
eq "inference: all pods on worker3" "Add nodeSelector pool: gpu" 2 "$(kubectl get pods -n $NS -l app=inference -o jsonpath='{.items[*].spec.nodeName}' 2>/dev/null | tr ' ' '\n' | grep -c worker3)"
eq "web-spread: 3 ready replicas" "Add nodeTaintsPolicy: Honor to the topologySpreadConstraint" 3 "$(kubectl get deploy web-spread -n $NS -o jsonpath='{.status.readyReplicas}' 2>/dev/null)"
check "my-answers.md has no TODO left" "Replace every TODO with your own words" bash -c '! grep -q TODO my-answers.md'
summary
