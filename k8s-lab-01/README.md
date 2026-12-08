# Lab 01: Deploy a cluster and run your first pods

**Interview topic:** cluster anatomy, pods, labels, namespaces, kubeconfig contexts
**Book:** *Kubernetes in Action* ch. 1-3 and appendix A (printed pp. 1-114, 534-538)
**Time:** 45 minutes
**Namespace used:** `lab01`

## Why this matters
Interviewers open with "what runs on a Kubernetes node and in the control plane?" and
"a pod is stuck, what do you do?" This lab makes you answer both from a live cluster.

## Setup
```bash
cd ..                              # interview-labs/
./_shared/create-cluster.sh        # 1 control-plane + 3 workers, as Docker containers
cd k8s-lab-01
kubectl create namespace lab01
```

## Homework

### Task 1: Read the cluster
1. `docker ps` shows the 4 "nodes". Explain to yourself why a node is a container here, and what that means for AKS (a node is a VM in a scale set).
2. List the system pods: `kubectl get pods -n kube-system -o wide`.
   Write down in `my-notes.md` which pod is the **API server, etcd, scheduler, controller manager, kube-proxy, CNI, DNS**.
3. Which of those run as *static pods* (started by the kubelet from files, not by a controller)? Find the manifest folder inside the control-plane container:
   `docker exec interview-labs-control-plane ls /etc/kubernetes/manifests`

### Task 2: Run and inspect a pod
1. `kubectl apply -f starter/web-pod.yaml`
2. Answer: which node is it on? What is its IP? What is its QoS class? (`kubectl get pod web -n lab01 -o wide`, `kubectl describe pod web -n lab01`)
3. Read its logs, exec into it, and `curl localhost` from inside: `kubectl exec -n lab01 web -- curl -s localhost` (hint: nginx image has no curl? try `wget -qO- localhost` or `kubectl port-forward`).

### Task 3: Labels and selectors
1. Add the label `tier=frontend` to the `web` pod **without editing the file**.
2. List only pods with `tier=frontend`; then show a `TIER` column for all pods in the namespace.
3. Remove the label, then re-add it. Which commands did you use?

### Task 4: Troubleshooting (the real homework)
`starter/broken-pod.yaml` should run an nginx pod named `broken`. It will not.
1. `kubectl apply -f starter/broken-pod.yaml`, then find out **why** it is not running using only `kubectl get`, `describe` and `events`.
2. Fix it. Write the root cause and the command that revealed it in `my-notes.md`.
3. Stuck? Open `HINTS.md` one level at a time.

### Task 5: Write a pod from scratch
Without copying the starter file, create a pod named `hello` (image `busybox:1.36`, label `app=hello`) that prints its hostname every 10 seconds.
Tip: `kubectl run hello --image=busybox:1.36 --dry-run=client -o yaml` generates a skeleton.

### Task 6: Contexts
1. Create a kubeconfig context named `lab01` that uses the `kind-interview-labs` cluster and defaults to namespace `lab01`.
2. Switch to it and confirm `kubectl get pods` shows your pods *without* `-n lab01`.
3. Switch back at the end of the lab.

### Task 7: Pods are not self-healing
Delete the `web` pod. Does it come back? Why not? Which resource (next labs) would bring it back?

## Done when
```bash
./verify.sh
```

## Cleanup
```bash
kubectl config use-context kind-interview-labs
kubectl delete namespace lab01
```

## Interview questions to rehearse aloud
- Name the control-plane components and what each does in one sentence.
- What is the difference between a pod and a container?
- A pod is `ImagePullBackOff`. List the four most likely causes.
- What is a kubeconfig context and why do people accidentally delete things in production with it?
