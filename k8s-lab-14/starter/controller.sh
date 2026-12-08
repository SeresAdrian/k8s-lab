#!/usr/bin/env bash
# A toy controller: turns each ModelServer into a Deployment named ms-<name>.
# Run:  ./starter/controller.sh      (Ctrl-C to stop)
# Complete the three TODOs (see README task 4).
NS=lab14
INTERVAL=3

reconcile() {
  local name="$1" model replicas uid ready
  model=$(kubectl get modelserver "$name" -n "$NS" -o jsonpath='{.spec.model}')
  uid=$(kubectl get modelserver "$name" -n "$NS" -o jsonpath='{.metadata.uid}')

  # TODO 1: read spec.replicas into $replicas
  replicas=

  # Desired state: one Deployment per ModelServer. (A real model server would run vLLM or Triton.)
  # TODO 2: add an ownerReferences block under metadata so the Deployment is garbage-collected with its owner
  kubectl apply -f - <<YAML
apiVersion: apps/v1
kind: Deployment
metadata:
  name: ms-$name
  namespace: $NS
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
  # TODO 3: patch .status.readyReplicas on the ModelServer (use the status subresource)
}

echo "controller started (namespace $NS), polling every ${INTERVAL}s"
while true; do
  for name in $(kubectl get modelservers -n "$NS" -o jsonpath='{.items[*].metadata.name}' 2>/dev/null); do
    reconcile "$name"
  done
  sleep "$INTERVAL"
done
