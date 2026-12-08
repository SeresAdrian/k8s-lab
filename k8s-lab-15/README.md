# Lab 15: NetworkPolicy and pod security

**Interview topic:** default-allow networking, NetworkPolicy (ingress/egress/DNS), securityContext, Pod Security Admission
**Book:** ch. 13 "Securing cluster nodes and the network" (printed pp. 375-403): 13.2 security contexts, 13.4 isolating the pod network. (PodSecurityPolicy in 13.3 was removed in Kubernetes 1.25; this lab uses its replacement, Pod Security Admission.)
**Time:** 75 minutes
**Namespaces:** `lab15` (network part), `lab15-psa` (pod security part)

## Why this matters
"How do you stop one team's pods from talking to another team's database?" and "how do you stop
containers from running as root?" You will lock down a small three-tier app, hit the classic
"egress deny broke DNS" trap, and make a pod pass the `restricted` pod security standard.

kind's default networking (kindnet) **does enforce NetworkPolicy**, so no extra CNI is needed here.
(On AKS you must enable a network policy engine, Azure NPM, Calico or Cilium, when creating the cluster.)

## Setup
```bash
kubectl create namespace lab15
kubectl apply -f starter/app.yaml
kubectl wait --for=condition=Ready pod --all -n lab15 --timeout=90s
```
(If the first test shows `000` for a pair that should work, wait ~10 seconds for cluster DNS to warm up and try again.)
The app: pods `frontend`, `backend`, `db` and `intruder` (all nginx, which includes `curl`), plus Services `backend` and `db`.
Helper for reachability tests (prints an HTTP code, or `000` on timeout/refusal):
```bash
reach(){ kubectl exec -n lab15 "$1" -- curl -s -m 3 -o /dev/null -w "%{http_code}\n" "$2"; }
# usage: reach frontend http://backend
```

## Homework

### Part A: NetworkPolicy

#### Task 1: Kubernetes networking is flat and open
Run `reach` for every pair you can think of (frontend, backend, db, intruder to backend and db). Record the result in the table in `my-answers.md`. Who can talk to the database right now?

#### Task 2: Default deny
Write a NetworkPolicy `default-deny-ingress` that selects **all pods** in `lab15` and allows **no** ingress. Re-run the matrix. What changed? Why did the Services stop working too? (Services don't bypass policy; they just load-balance to pod IPs that are now unreachable.)

#### Task 3: Allow only frontend to backend (troubleshooting)
`starter/allow-frontend.yaml` is meant to let `frontend` (label `role=frontend`) reach `backend` on port 80. Apply it.
1. `reach frontend http://backend` still fails. Find out why using `kubectl describe networkpolicy allow-frontend -n lab15` and `kubectl get pods -n lab15 --show-labels`.
2. Fix it. `intruder` must still be blocked.

#### Task 4: Protect the database
Write `allow-backend-to-db`: only pods labelled `role=backend` may reach `db` on port 80. Confirm `frontend -> db` and `intruder -> db` are blocked but `backend -> db` works.
(Run it from the backend pod: `kubectl exec -n lab15 backend -- curl -s -m 3 -o /dev/null -w "%{http_code}\n" http://db`.)

#### Task 5: Egress control and the DNS trap
1. Write a policy that denies **all egress** from the `backend` pod (`policyTypes: [Egress]`, no egress rules).
2. From backend, `curl http://db` now fails. Find out whether it fails on **name resolution** or on the **connection**: run `kubectl exec -n lab15 backend -- curl -sS -m 3 http://db` and read curl's message (`Resolving timed out` = DNS; `Connection timed out` = the TCP connection). Then try the db pod's IP instead of the name and compare the messages.
3. Replace the policy so that backend may egress **only** to (a) cluster DNS (kube-dns pods in `kube-system`, port 53 on UDP **and** TCP) and (b) `db` on port 80. Confirm `curl http://db` works again and backend can no longer reach `frontend`'s pod IP.
4. Why must you allow DNS explicitly whenever you deny egress?

#### Task 6 (stretch): Across namespaces
Create namespace `lab15-other` with a client pod. Allow ingress to `backend` from that namespace only, using a `namespaceSelector` on the label `kubernetes.io/metadata.name`. What is the difference between `from: [{podSelector}, {namespaceSelector}]` as **two list items** vs **one item with both keys**? (OR vs AND; a very common mistake.)

### Part B: Pod security

#### Task 7: Enforce the `restricted` standard
```bash
kubectl create namespace lab15-psa
kubectl label namespace lab15-psa pod-security.kubernetes.io/enforce=restricted
kubectl apply -n lab15-psa -f starter/insecure-pod.yaml
```
1. The pod is rejected. Read the **full list** of violations in the error.
2. Fix the pod (`securityContext` at pod and container level) until it is admitted and Running. Use the violations as your checklist. Also set `readOnlyRootFilesystem: true` (not required by `restricted`, but good practice).
3. Prove it from inside: `kubectl exec -n lab15-psa secure -- id` (not root), and writing to `/` fails while writing to a mounted `emptyDir` works.

#### Task 8: The three PSA modes
`enforce` rejects, `warn` returns a warning but admits, `audit` records an audit event. Change the label on the namespace from `enforce` to `warn`, then create the insecure pod under a new name (the name `secure` is already taken by your fixed pod): `sed 's/name: secure/name: insecure/' starter/insecure-pod.yaml | kubectl apply -n lab15-psa -f -`. What do you see now? (Delete it afterwards.) Which mode would you use to *roll out* the standard gradually?

### Task 9: Design (my-answers.md)
Describe the baseline network and pod-security setup you would give every new team namespace on AKS (default-deny, DNS allow, PSA label, quotas), and why the network policy engine has to be chosen at cluster creation.

## Done when
```bash
./verify.sh
```

## Cleanup
```bash
kubectl delete namespace lab15 lab15-psa lab15-other --ignore-not-found
```

## Interview questions to rehearse aloud
- By default, can any pod talk to any pod? How do you change that?
- Why does denying egress break DNS and how do you fix it?
- NetworkPolicy semantics: what does an empty `podSelector` mean? What is OR vs AND in `from`?
- What replaced PodSecurityPolicy? Name the three standards and the three modes.
- Why `runAsNonRoot`, `readOnlyRootFilesystem`, `drop: ["ALL"]`, `allowPrivilegeEscalation: false`?
