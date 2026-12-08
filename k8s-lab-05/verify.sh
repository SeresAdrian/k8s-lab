#!/usr/bin/env bash
cd "$(dirname "$0")"; source ../_shared/lib.sh
NS=lab05
echo "Lab 05 verification"
eq "Service web has 2 ready endpoints" "Fix the Service selector (compare with pod labels)" 2 "$(kubectl get endpointslices -n $NS -l kubernetes.io/service-name=web -o jsonpath='{range .items[*].endpoints[*]}{.addresses[0]}{"\n"}{end}' 2>/dev/null | grep -c .)"
eq "web-headless is headless" "clusterIP: None" None "$(kubectl get svc web-headless -n $NS -o jsonpath='{.spec.clusterIP}' 2>/dev/null)"
eq "web-np is NodePort 30080" "type: NodePort, nodePort: 30080" 30080 "$(kubectl get svc web-np -n $NS -o jsonpath='{.spec.ports[0].nodePort}' 2>/dev/null)"
eq "curl localhost:18080 answers 200" "Is the cluster from _shared/kind-config.yaml (port 18080 -> 30080)?" 200 "$(curl -s -o /dev/null -m 5 -w '%{http_code}' localhost:18080)"
eq "external-db is ExternalName example.com" "type: ExternalName, externalName: example.com" example.com "$(kubectl get svc external-db -n $NS -o jsonpath='{.spec.externalName}' 2>/dev/null)"
eq "no stray unlabelled web pods left" "Delete the pod you removed the label from" 0 "$(kubectl get pods -n $NS -o jsonpath='{range .items[*]}{.metadata.name}{" "}{.metadata.labels.app}{"\n"}{end}' | grep '^web-' | grep -vc ' web$')"
check "my-answers.md has no TODO left" "Replace every TODO with your own words" bash -c '! grep -q TODO my-answers.md'
summary
