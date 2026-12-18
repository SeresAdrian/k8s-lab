# Kubernetes interview labs

Hands-on homework that turns the most interview-relevant parts of *Kubernetes in Action*
(Marko Luksa) into labs you run on a local cluster. Each lab has tasks, hints, solutions and a
checker script. Start at lab 01 and go in order.

The ranked "what to learn" guide that these labs come from is one folder up:
`../kubernetes-in-action-interview-guide.html` (open it in a browser).

## Status: what exists today

| Lab | Topic | Book chapters | Time | Status |
|---|---|---|---|---|
| 01 | Deploy a cluster, first pods, labels, contexts | 1-3, App. A | 45 min | Written and tested |
| 02 | Trace `kubectl apply` through the control plane | 11 | 60 min | Written and tested |
| 03 | Requests, limits, QoS, OOMKilled, throttling, quotas | 14 | 60 min | Written and tested |
| 04 | GPU-style node pool: taints, tolerations, affinity, spread | 16, 14.1.4 | 75 min | Written and tested |
| 05 | Services, DNS, headless, NodePort, kube-proxy | 5, 11.5 | 60 min | Written and tested |
| 06a | ReplicaSets: selectors, ownership, adoption, quarantine (do just before 06) | 4.2-4.3 | 45 min | Written and tested |
| 06 | Deployments: rollouts, stuck rollouts, rollback | 9 | 60 min | Written and tested |
| 07 | Liveness, readiness, startup probes | 4.1, 5.5 | 60 min | Written and tested |
| 08 | PV/PVC, reclaim policy, the zonal-disk trap | 6 | 60 min | Written and tested |
| 09 | Autoscaling with the HPA | 15 | 60 min | Written and tested |
| 10 | RBAC and ServiceAccounts | 12 | 60 min | Written and tested |
| 11 | StatefulSets | 10 | 60 min | Written and tested |
| 12 | ConfigMaps and Secrets | 7 | 45 min | Written and tested |
| 13 | Graceful shutdown, SIGTERM, preStop | 17.2-17.3 | 45 min | Written and tested |
| 14 | CRDs and a small custom controller (shell script) | 18.1 | 75 min | Written and tested |
| 15 | NetworkPolicy, securityContext, Pod Security Admission | 13 | 75 min | Written and tested |
| 16 | AKS capstone (tainted pool, Workload Identity, KEDA) | none (Azure) | 2-3 h | Written, **NOT run** (needs Azure, costs money) |

So "start at 01 and go to the last one" works for **01 to 15 (including 06a, which goes between 05 and 06) on your local cluster**. Lab 16 is
the optional Azure capstone: it exists, but I could not run it (see below), so treat it as a
careful draft.

"Tested" means I ran the broken starter files, applied the solution files and ran `verify.sh`
against a real kind cluster (Kubernetes v1.37) and confirmed the lab text matches what actually
happens. Where it didn't, I corrected the text (for example, in lab 13 Kubernetes gives a
container a short extra window after the grace period expires, so the lab uses a slower cleanup
to show the kill).

Lab 16 is the one exception to "tested" and cannot run on kind. It needs an Azure subscription and the `az` CLI, which is not
installed on this machine (`brew install azure-cli`), and it creates billable resources.

## Prerequisites

- Docker running, plus `kind` and `kubectl` (versions used: kind 0.33, kubectl 1.37)
- macOS or Linux with `bash`, `curl`, `python3`
- Internet access (images come from Docker Hub; lab 09 downloads metrics-server)
- About 8 GB free for Docker, since the cluster is 4 containers

## Quick start

```bash
cd <path-to>/interview-labs
./_shared/create-cluster.sh          # creates the kind cluster "interview-labs" and switches to it
cd k8s-lab-01
cat README.md                         # read the tasks, then do them
```

The cluster is named `interview-labs`, so it does not clash with your existing `dev` and `lab`
kind clusters. It uses host ports **18080** and **18081** for the same reason (your `lab`
cluster already holds 8080).

Check which cluster `kubectl` is pointed at before every lab:

```bash
kubectl config current-context        # should print kind-interview-labs
```

## How to work through each lab

1. **Read `README.md`**: goal, why it matters in an interview, tasks, "done when".
2. **Do the tasks yourself.** The starter files contain deliberate bugs. Don't open `SOLUTION.md` yet.
3. **Use `NOTES.md`** for the concept cheat sheet, any time.
4. **Stuck?** Open `HINTS.md` one level at a time (L1 is a nudge, the last level is nearly the answer).
5. **Write your answers** in `my-answers.md` (or `my-notes.md` in lab 01). Replace every `TODO` in your own words. Explaining it out loud or in writing is the actual interview practice.
6. **Check yourself:** `./verify.sh`. It prints PASS/FAIL per item and a hint for each FAIL. It checks cluster state, so it only passes after you did the work, and it also fails while any `TODO` is left.
7. **Compare with `SOLUTION.md`** and the files in `solution/`. Read the "interview answers" at the bottom.
8. **Clean up** with the commands at the end of the lab README, then move on.

What is in each lab folder:

| File | Purpose |
|---|---|
| `README.md` | Tasks, target state, cleanup, interview questions to rehearse aloud |
| `NOTES.md` | Concept cheat sheet and useful commands |
| `HINTS.md` | Progressive hints for the troubleshooting tasks |
| `SOLUTION.md` | Answers and explanations |
| `starter/` | Manifests you start from (some are intentionally broken) |
| `solution/` | Fixed manifests |
| `my-answers.md` | Your written answers (template with `TODO`s) |
| `verify.sh` | Automated check |

## Things that carry over between labs (read before skipping around)

Each lab uses its own namespace (`lab01`, `lab02`, ...), so deleting the namespace resets it.
These few things live **outside** the namespace and need explicit cleanup:

| Lab | What it changes | Cleanup |
|---|---|---|
| 02 | Cordons worker nodes in Task 7 | `kubectl uncordon` all three workers |
| 04 | Taints and labels worker3 and adds a fake `example.com/gpu` resource | The cleanup block in lab 04's README (later labs assume worker3 is a normal node) |
| 08 | Creates PVs and a `keep` StorageClass | `kubectl delete pv --all` and `kubectl delete sc keep` (only safe on this throwaway cluster) |
| 09 | Installs metrics-server in `kube-system` | Optional, the README shows how |
| 10 | Creates a ClusterRole and ClusterRoleBinding | Cleanup block in the README |
| 14 | Creates a cluster-scoped CRD `modelservers.ai.example.com` and runs a local controller script | Stop the script (Ctrl-C), then `kubectl delete crd modelservers.ai.example.com` |
| 15 | Extra namespaces `lab15-psa` and `lab15-other` | The cleanup block in lab 15's README |
| 16 | **Creates real Azure resources that cost money** (AKS, node pools, Key Vault, identity) | `scripts/99-cleanup.sh` the same day, then confirm with `az group exists` |
| 01 | Adds a kubeconfig context named `lab01` | `kubectl config delete-context lab01` |

## Starting over

```bash
./_shared/delete-cluster.sh           # deletes ONLY the interview-labs cluster
./_shared/create-cluster.sh           # fresh cluster
```

## When something does not work

| Symptom | Likely cause and fix |
|---|---|
| `create-cluster.sh` says a port is already allocated | Another container holds 18080/18081. Stop it, or change `hostPort` in `_shared/kind-config.yaml` |
| `kubectl` talks to the wrong cluster | `kubectl config use-context kind-interview-labs` |
| `verify.sh` says "connection refused" or can't find resources | Cluster not running (`kind get clusters`, `docker ps`) |
| Pods stuck `ImagePullBackOff` on a *correct* manifest | No internet or Docker Hub rate limit. Retry later |
| `curl localhost:18080` hangs in lab 05 | Wait ~10s for kube-proxy rules, check `kubectl get svc -n lab05` |
| Lab 09 `kubectl top` says metrics unavailable | Wait about a minute after `./install-metrics-server.sh` |
| `verify.sh` fails only on "no TODO left" | You still have a `TODO` in `my-answers.md` |
| Something is broken after a lab | `kubectl delete namespace labNN` and redo it |

Scheduler and probe messages are copied from Kubernetes v1.37. Older clusters may word them
differently (for example "volume node affinity conflict" versus "didn't match
PersistentVolume's node affinity"); the lab texts mention both where it matters.

## Suggested pacing

| Day | Labs | Interview skill |
|---|---|---|
| 1 | 01, 02 | Cluster anatomy, the apply chain |
| 2 | 03, 07 | Resources, QoS, probes: the "why is my pod restarting" answers |
| 3 | 05, 06a, 06 | Services, ReplicaSets and safe rollouts |
| 4 | 04, 09 | GPU-pool scheduling and autoscaling (the AI-infra core) |
| 5 | 08, 10 | Storage traps and RBAC |
| 6 | 11, 12 | Stateful workloads and configuration |
| 7 | 13, 14 | Graceful shutdown, CRDs and the operator pattern |
| 8 | 15 | Network policy and pod security |
| 9 (optional, costs money) | 16 | Put it together on AKS |
| 10 | Revisit your `my-answers.md` files and answer the "interview questions" out loud | |

## Not documented yet (honest list)

- **Lab 16 was never run.** The `az` CLI is not installed where it was written and the lab creates
  billable Azure resources. I checked what I could: all scripts pass `bash -n`, the manifests pass a
  server-side dry run on a kind cluster, and the YAML templates render correctly. The `az` flags are
  from my knowledge of Azure's CLI and may have changed; the lab says so at the top and tells you to
  trust `az <command> --help` over the text. If you run it, tell me what broke so I can fix it.
- Lab 13's optional stretch (counting failed requests during a rollout) is described but not
  guaranteed to show failures on a small local cluster; the lab says so.
- There is no automated "run everything" script. Each lab is meant to be done by hand.
- The Azure and AI-specific material (GPU operator, KEDA, Workload Identity) is my addition
  to what the book covers, because the 2017 book predates it. The lab texts mark those parts.

## Existing folders next to this one

`../k8s-lab-01` (your frontend/backend/database app), `../k8s-lab` and `../k8s-playground` are
yours and were not modified. They are unrelated to the labs in this folder, even though the
names look similar.
