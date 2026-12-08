#!/usr/bin/env bash
cd "$(dirname "$0")"; source ../_shared/lib.sh
NS=lab10; AS=system:serviceaccount:lab10:reader
can() { kubectl auth can-i "$@" --as=$AS 2>/dev/null; }
echo "Lab 10 verification"
eq "reader CAN list pods in lab10" "Fix the Role verbs (list) and the RoleBinding subject name" yes "$(can list pods -n $NS)"
eq "reader CANNOT delete pods in lab10" "Least privilege: only get/list/watch" no "$(can delete pods -n $NS)"
eq "reader CANNOT list pods in kube-system" "Use a Role, not a ClusterRole, for pods" no "$(can list pods -n kube-system)"
eq "reader CANNOT get secrets in lab10" "Don't grant secrets" no "$(can get secrets -n $NS)"
eq "reader CAN list nodes (ClusterRole)" "Task 4: ClusterRole node-viewer + ClusterRoleBinding" yes "$(can list nodes)"
CODE=$(kubectl exec -n $NS api-client -- sh -c 'curl -s -o /dev/null -w "%{http_code}" --cacert /var/run/secrets/kubernetes.io/serviceaccount/ca.crt -H "Authorization: Bearer $(cat /var/run/secrets/kubernetes.io/serviceaccount/token)" https://kubernetes.default.svc/api/v1/namespaces/lab10/pods' 2>/dev/null)
eq "pod gets HTTP 200 for pods in lab10 (using its own token)" "Does pod api-client use serviceAccountName: reader?" 200 "$CODE"
eq "pod no-token has automountServiceAccountToken: false" "Task 5" false "$(kubectl get pod no-token -n $NS -o jsonpath='{.spec.automountServiceAccountToken}' 2>/dev/null)"
check "my-answers.md has no TODO left" "Replace every TODO with your own words" bash -c '! grep -q TODO my-answers.md'
summary
