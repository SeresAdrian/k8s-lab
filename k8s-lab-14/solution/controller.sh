#!/usr/bin/env bash
# A toy controller: turns each ModelServer into a Deployment named ms-<name>.
# Run:  ./starter/controller.sh      (Ctrl-C to stop)
NS=lab14
INTERVAL=3

reconcile() {
  local name="$1" model replicas uid ready
  model=$(kubectl get modelserver "$name" -n "$NS" -o jsonpath='{.spec.model}')
  uid=$(kubectl get modelserver "$name" -n "$NS" -o jsonpath='{.metadata.uid}')

  replicas=$(kubectl get modelserver "$name" -n "$NS" -o jsonpath='{.spec.replicas}')

  # Desired state: one Deployment per ModelServer. (A real model server would run vLLM or Triton.)
  kubectl apply -f - <<YAML
apiVersion: apps/v1
kind: Deployment
metadata:
  name: ms-$name
  namespace: $NS
  ownerReferences:
    - apiVersion: ai.example.com/v1
      kind: ModelServer
      name: $name
      uid: $uid
      controller: true
      blockOwnerDeletion: true
  labels:
    app: ms-$name
    model: $model
spec:
  replicas: ${replicas:-1}
  selector:
    matchLabels: {app: ms-$name}
  template:
    metadata:
      labels: {app: ms-$name, model: $model}
    spec:
      containers:
        - name: server
          image: nginx:1.27
          env:
            - {name: MODEL, value: "$model"}
YAML

  # Report what we observe back on the ModelServer
  ready=$(kubectl get deployment "ms-$name" -n "$NS" -o jsonpath='{.status.readyReplicas}' 2>/dev/null)
  kubectl patch modelserver "$name" -n "$NS" --subresource=status --type=merge -p "{\"status\":{\"readyReplicas\":${ready:-0}}}" >/dev/null
}

echo "controller started (namespace $NS), polling every ${INTERVAL}s"
while true; do
  for name in $(kubectl get modelservers -n "$NS" -o jsonpath='{.items[*].metadata.name}' 2>/dev/null); do
    reconcile "$name"
  done
  sleep "$INTERVAL"
done
