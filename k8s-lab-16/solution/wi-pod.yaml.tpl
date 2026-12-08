apiVersion: v1
kind: ServiceAccount
metadata:
  name: ${SA_NAME}
  namespace: ${K8S_NS}
  annotations:
    azure.workload.identity/client-id: ${CLIENT_ID}
---
apiVersion: v1
kind: Pod
metadata:
  name: wi-test
  namespace: ${K8S_NS}
  labels:
    azure.workload.identity/use: "true"
spec:
  serviceAccountName: ${SA_NAME}
  restartPolicy: Never
  containers:
    - name: az
      image: mcr.microsoft.com/azure-cli
      command: ["bash", "-c"]
      args:
        - |
          if [ -z "$AZURE_FEDERATED_TOKEN_FILE" ]; then
            echo "no federated token file: the workload identity webhook did not mutate this pod"; sleep 3600; exit 1
          fi
          az login --service-principal -u "$AZURE_CLIENT_ID" -t "$AZURE_TENANT_ID" \
            --federated-token "$(cat "$AZURE_FEDERATED_TOKEN_FILE")" --allow-no-subscriptions >/dev/null
          echo "secret value: $(az keyvault secret show --vault-name ${KV} --name ${SECRET_NAME} --query value -o tsv)"
          sleep 3600
