# Lab 05: Services, DNS and endpoints

**Interview topic:** ClusterIP/NodePort/headless/ExternalName, endpoints, DNS, kube-proxy, "service has no endpoints"
**Book:** ch. 5 "Services" (printed pp. 120-157) and 11.5 "How services are implemented" (pp. 339-341)
**Time:** 60 minutes
**Namespace:** `lab05`

## Why this matters
Networking is the most common troubleshooting topic. "I created a Service and nothing answers"
is almost always one of: selector mismatch, readiness failing, wrong port/targetPort.

## Setup
```bash
kubectl create namespace lab05
kubectl apply -f starter/web.yaml
kubectl run tester -n lab05 --image=busybox:1.28 --restart=Never --command -- sleep 3600   # your debug pod
# (busybox 1.28 on purpose: newer busybox versions have a buggy nslookup)
```

## Homework

### Task 1: The Service with no endpoints (troubleshooting)
`starter/web.yaml` creates a 2-replica nginx Deployment (`app=web`) and a Service `web`.
1. From the tester pod: `kubectl exec -n lab05 tester -- wget -qO- -T 3 web`. It fails. 
2. Find the cause using `kubectl get svc,endpointslices -n lab05` (the older `kubectl get endpoints` still works but is deprecated since v1.33) and `kubectl describe svc web -n lab05`.
3. Fix it **in the Service**, not by relabeling pods. Write the root cause and the single most useful command in `my-answers.md`.

### Task 2: DNS
1. From the tester pod, resolve: `web`, `web.lab05`, `web.lab05.svc.cluster.local`. All three work. Why?
   (Read `/etc/resolv.conf` in the pod: search domains and `ndots`.)
2. Which Pod serves DNS and what Service IP does the pod point at? (`kubectl get svc -n kube-system`)
3. What would break if the tester pod lived in another namespace and used just `web`?

### Task 3: Headless Service
Create a Service `web-headless` (`clusterIP: None`, same selector, port 80). Compare `nslookup web` and `nslookup web-headless` from the tester.
Why do StatefulSets need this? (Preview of lab 11.)

### Task 4: NodePort and reaching it from your Mac
1. Create Service `web-np` of type `NodePort` with `nodePort: 30080`.
2. The kind config maps host port **18080** to node port 30080 on the control-plane node. Run `curl -s localhost:18080 | head -4` on your Mac.
4. The pod isn't on the control-plane node. How does the packet get there? (Task 5.)
3. The connection can be reached through the port 18080. Why? Answer this based on the asumption the NodePort has the value set on 30080.

### Task 5: Look at kube-proxy's rules
Kind runs kube-proxy in iptables mode. Look at the rules on a worker node:
```bash
docker exec interview-labs-worker sh -c 'iptables-save -t nat | grep -E "lab05/web" '
```
1. Find the chain that picks a random backend pod (`statistic mode random`).
2. Find the DNAT to a pod IP. Match it with `kubectl get pods -n lab05 -o wide`.
3. What happens to these rules if a pod becomes NotReady?

### Task 6: Quarantine a pod
Remove the label `app=web` from one running pod (do **not** delete it).
1. What happens to the Service endpoints? To the Deployment (look at pod count)? 
2. Why is this a useful trick during an incident?
3. Clean up the stray pod afterwards.

### Task 7: ExternalName
Create a Service `external-db` of type `ExternalName` pointing to `example.com`. `nslookup external-db` from the tester: what record type comes back? Why is there no proxying?

### Stretch: Ingress
Install an ingress controller of your choice and expose `web` on a hostname (the kind config maps host port 18081 to port 80 of the control-plane node, which carries the label `ingress-ready=true`). Note: the widely used ingress-nginx project was announced for retirement in March 2026, so check the current status and consider Traefik or a Gateway API implementation. Also answer: Ingress vs Gateway API, one sentence each.

## Done when
```bash
./verify.sh
```

## Cleanup
```bash
kubectl delete namespace lab05
```

## Interview questions to rehearse aloud
- A Service has no endpoints. Give the checklist in order.
- What is the difference between `port`, `targetPort` and `nodePort`?
- Why can't you `ping` a ClusterIP?
- How does a request to a ClusterIP reach a pod? (No process is listening on the ClusterIP.)
- When do you use a headless Service?
