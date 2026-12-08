#!/usr/bin/env bash
cd "$(dirname "$0")"; source ../_shared/lib.sh
NS=lab15
reach() { kubectl exec -n $NS "$1" -- curl -s -m 3 -o /dev/null -w "%{http_code}" "$2" 2>/dev/null; }
echo "Lab 15 verification"
check "a default-deny ingress policy exists (empty podSelector)" "Task 2: podSelector: {} with policyTypes: [Ingress]" bash -c "kubectl get netpol -n $NS -o json | grep -q '\"podSelector\": {}'"
eq "frontend -> backend works" "Task 3: fix the typo in the allow-frontend selector" 200 "$(reach frontend http://backend)"
eq "intruder -> backend is blocked" "Only role=frontend may reach backend" 000 "$(reach intruder http://backend)"
eq "frontend -> db is blocked" "Task 4: only role=backend may reach db" 000 "$(reach frontend http://db)"
eq "intruder -> db is blocked" "Task 4" 000 "$(reach intruder http://db)"
eq "backend -> db works (by name: egress + DNS allowed)" "Task 5: egress policy must allow kube-dns on 53 UDP+TCP and db on 80" 200 "$(reach backend http://db)"
FIP=$(kubectl get pod frontend -n $NS -o jsonpath='{.status.podIP}' 2>/dev/null)
eq "backend -> frontend pod IP is blocked (egress restricted)" "The backend egress policy should allow only DNS and db" 000 "$(reach backend http://$FIP)"
PSA=$(kubectl get ns lab15-psa -o jsonpath='{.metadata.labels.pod-security\.kubernetes\.io/enforce}' 2>/dev/null)
eq "namespace lab15-psa enforces 'restricted'" "kubectl label namespace lab15-psa pod-security.kubernetes.io/enforce=restricted" restricted "$PSA"
eq "pod secure is Running in lab15-psa" "Fix the securityContext until the pod is admitted" Running "$(kubectl get pod secure -n lab15-psa -o jsonpath='{.status.phase}' 2>/dev/null)"
check "an insecure pod is rejected by PSA" "Namespace needs enforce=restricted (not warn)" bash -c "! sed 's/name: secure/name: verify-insecure/' starter/insecure-pod.yaml | kubectl apply --dry-run=server -n lab15-psa -f -"
eq "secure runs as non-root (uid 10001)" "runAsUser: 10001" 10001 "$(kubectl exec -n lab15-psa secure -- id -u 2>/dev/null)"
check "secure cannot write to the root filesystem" "readOnlyRootFilesystem: true" bash -c "! kubectl exec -n lab15-psa secure -- sh -c 'touch /x' 2>/dev/null"
check "my-answers.md has no TODO left" "Replace every TODO with your own words" bash -c '! grep -q TODO my-answers.md'
summary
