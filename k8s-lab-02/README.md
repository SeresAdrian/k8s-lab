# Lab 02: Trace what happens when you `kubectl apply`

**Interview topic:** control-plane internals, the watch/reconcile model, who creates what
**Book:** ch. 11 "Understanding Kubernetes internals" (printed pp. 309-345), especially 11.2 "How controllers cooperate" (pp. 330-332)
**Time:** 60 minutes
**Namespace:** `lab02`

## Why this matters
"Walk me through everything that happens between `kubectl apply -f deployment.yaml` and the first
request reaching the container" is the most reliable senior-level question. You will watch every
step happen, then write the answer in your own words.

## Setup
```bash
kubectl create namespace lab02
```
Open **three terminals** (or tmux panes), all with the lab cluster context.

## Homework

### Task 1: Watch the chain
Terminal A:
```bash
kubectl get events -n lab02 --watch
```
Terminal B:
```bash
kubectl get deploy,rs,pods -n lab02 --watch
```
Terminal C:
```bash
kubectl apply -f starter/web-deploy.yaml
```
Fill in the table in `my-answers.md`: the **ordered** events, **which component** emitted each
(look at the `From` column), and what that component does.

### Task 2: Follow the ownership chain
Find the `ownerReferences` of a pod, then of its ReplicaSet:
```bash
kubectl get pod -n lab02 -o jsonpath='{.items[0].metadata.ownerReferences}'
```
Write the chain `Pod -> ? -> ?` in `my-answers.md`. Why does this chain exist? (Hint: garbage collection and who reacts to what.)

### Task 3: Reconciliation
1. Delete one pod. Watch terminal B. Who recreated it, and how did it *know*?
2. Explain **level-triggered vs edge-triggered** in two sentences. Why does a controller that was down for 10 minutes still fix things when it restarts?

### Task 4: See the API
1. `kubectl get pods -n lab02 -v=8 2>&1 | grep -E "GET|Response Status" | head`. Which HTTP verb and URL did kubectl use?
2. Start `kubectl proxy --port=8001 &` and run:
   `curl -s "localhost:8001/api/v1/namespaces/lab02/pods?watch=true"` in one terminal, then delete a pod in another. What do you see? This is exactly how every controller learns about changes.

### Task 5: Look inside etcd
Everything you apply is stored in etcd. Read it directly:
```bash
kubectl -n kube-system exec etcd-interview-labs-control-plane -- etcdctl \
  --endpoints=https://127.0.0.1:2379 \
  --cacert=/etc/kubernetes/pki/etcd/ca.crt \
  --cert=/etc/kubernetes/pki/etcd/server.crt \
  --key=/etc/kubernetes/pki/etcd/server.key \
  get /registry/deployments/lab02/web --keys-only
```
List all keys under `/registry/pods/lab02/`. Answer: who is allowed to talk to etcd in a real cluster? Why is that important for security and backups?

### Task 6: Bypass the scheduler
The scheduler works by writing `spec.nodeName`. Prove it:
1. Create a pod `pinned` (nginx) that sets `spec.nodeName: interview-labs-worker2` directly.
2. Compare `kubectl describe pod pinned` Events with a normal pod. Which event is missing? Why?

### Task 7 (troubleshooting): a controller that "does nothing"
Cordon **all three workers**, scale the deployment to 0, then to 5:
```bash
kubectl cordon interview-labs-worker interview-labs-worker2 interview-labs-worker3
```
(Remember to `uncordon` all three afterwards.) Which pods are Pending? Which component produced the Pending state: the Deployment controller, the ReplicaSet controller or the scheduler? Prove it with events.

### Stretch: node failure
`docker stop interview-labs-worker3`, then `kubectl get nodes -w`. How long until the node is `NotReady`? Do its pods move immediately? (Look up `node-monitor-grace-period` and the default `tolerationSeconds: 300` for `node.kubernetes.io/not-ready`.)
Restore with `docker start interview-labs-worker3`.

## Done when
```bash
./verify.sh
```

## Cleanup
```bash
kubectl uncordon interview-labs-worker interview-labs-worker2 interview-labs-worker3 2>/dev/null
kubectl delete namespace lab02
pkill -f "kubectl proxy" 2>/dev/null
```

## Interview questions to rehearse aloud
- Explain `kubectl apply` end to end. Which component actually starts the container?
- Why do controllers use watches and not polling?
- What happens if the scheduler is down? Do running pods die? Do new pods start?
- What happens if etcd is down? If the API server is down?
