#!/usr/bin/env bash
cd "$(dirname "$0")"; source ../_shared/lib.sh
NS=lab14
echo "Lab 14 verification"
check "CRD modelservers.ai.example.com exists" "kubectl apply -f starter/crd.yaml" kubectl get crd modelservers.ai.example.com
BAD=$(mktemp); cat > "$BAD" <<YAML
apiVersion: ai.example.com/v1
kind: ModelServer
metadata: {name: verify-toobig, namespace: $NS}
spec: {model: m, replicas: 50}
YAML
check "replicas: 50 is rejected by the CRD schema" "Add minimum/maximum to spec.replicas in the CRD and re-apply" bash -c "! kubectl apply --dry-run=server -f $BAD"
rm -f "$BAD"
eq "ModelServer demo exists (replicas 2)" "kubectl apply -f starter/modelserver-demo.yaml" 2 "$(kubectl get modelserver demo -n $NS -o jsonpath='{.spec.replicas}' 2>/dev/null)"
eq "Deployment ms-demo has 2 replicas" "Run the controller (./starter/controller.sh) with TODO 1 done" 2 "$(kubectl get deploy ms-demo -n $NS -o jsonpath='{.spec.replicas}' 2>/dev/null)"
eq "Deployment ms-demo is owned by the ModelServer" "TODO 2: ownerReferences with kind ModelServer" ModelServer "$(kubectl get deploy ms-demo -n $NS -o jsonpath='{.metadata.ownerReferences[0].kind}' 2>/dev/null)"
eq "Deployment ms-demo is labelled with the model" "The controller template sets label model=\$model" tiny-llm "$(kubectl get deploy ms-demo -n $NS -o jsonpath='{.metadata.labels.model}' 2>/dev/null)"
eq "ModelServer status.readyReplicas is 2" "TODO 3: patch the status subresource (wait a few seconds for pods to be Ready)" 2 "$(kubectl get modelserver demo -n $NS -o jsonpath='{.status.readyReplicas}' 2>/dev/null)"
check "controller.sh has no TODO left" "Complete the three TODOs in starter/controller.sh" bash -c '! grep -q TODO starter/controller.sh'
check "my-answers.md has no TODO left" "Replace every TODO with your own words" bash -c '! grep -q TODO my-answers.md'
summary
