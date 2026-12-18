# Guidance for Claude working in this folder

This folder holds hands-on Kubernetes interview labs (see `README.md` for the human-facing guide).
The user is preparing for DevOps / AI-infrastructure interviews (Kubernetes, AKS, GPU workloads).

## Tutor mode (default)
- The user does the labs themselves. **Do not open or quote `SOLUTION.md`, `solution/`, or later `HINTS.md` levels unless asked.** Give the smallest useful nudge first (point at a command to run or a section to read), and give the answer only when they say they are stuck or ask for it.
- When they paste output or an error, explain what it means and what to look at next.
- Encourage writing answers in `my-answers.md` in their own words. Don't fill it in for them.
- Run `./verify.sh` for them only when asked; report PASS/FAIL faithfully.

## Cluster safety
- The lab cluster is the kind cluster `interview-labs` (context `kind-interview-labs`). Always confirm `kubectl config current-context` before running anything that changes state, and prefer `--context kind-interview-labs`.
- The user also has kind clusters `dev` and `lab` and sibling project folders (`../k8s-lab-01`, `../k8s-lab`, `../k8s-playground`). **Never touch them.** `kind delete cluster` must always name `interview-labs` explicitly.
- Cross-lab state (taints, cordons, PVs, ClusterRoles, kubeconfig contexts) is listed in `README.md`. Clean it up after the relevant lab.
- Creating or deleting the cluster, or deleting namespaces the user is using, needs their go-ahead.

## Lab layout (follow it when adding labs)
Each `k8s-lab-NN/` contains: `README.md` (goal, interview link, book chapters with printed page numbers, setup, numbered tasks, target state, "Done when", cleanup, interview questions), `NOTES.md`, `HINTS.md` (L1..L4, increasingly explicit), `SOLUTION.md` (with short model interview answers), `my-answers.md` (template with `TODO`), `starter/` (some deliberately broken), `solution/`, and an executable `verify.sh` that sources `../_shared/lib.sh` (`check`, `eq`, `summary`) and fails while any `TODO` remains.
- Namespace per lab: `labNN`. Cluster-scoped changes must be listed in the lab's cleanup and in `README.md`.
- Test every lab on a real cluster before declaring it done: run the broken starter, confirm the failure matches the text, apply the solution, run `verify.sh`. Use a separate `KUBECONFIG` file so the user's current context is not changed.
- Page numbers cited are the book's **printed** pages (PDF page minus 32).

## Facts learned while building (keep the labs consistent with these)
- kind node image runs Kubernetes v1.37; kube-proxy is in iptables mode; default StorageClass `standard` (rancher.io/local-path, `WaitForFirstConsumer`).
- Host ports are 18080 (NodePort 30080) and 18081 (port 80), because 8080 is used by the user's `lab` cluster.
- Use `busybox:1.28` for `nslookup` (newer busybox versions resolve service names incorrectly). Use `busybox:1.36` otherwise; `curlimages/curl` for API calls with a ServiceAccount token.
- `kubectl get endpoints` is deprecated since v1.33: prefer EndpointSlices in new text.
- Pods whose PID 1 is `sleep`/`sh` ignore SIGTERM and take the full 30s to terminate; set `terminationGracePeriodSeconds` in labs where replacement speed matters.
- A cordoned single node does not make pods Pending while other workers have room; cordon all workers to demonstrate `FailedScheduling`.
- ingress-nginx was announced for retirement in March 2026; don't pin it in labs.
- When a pod's grace period expires during `preStop`, Kubernetes still sends SIGTERM but allows only ~2 extra seconds before SIGKILL. Output of `preStop` exec hooks does not appear in container logs.
- CRD schema changes don't re-validate existing objects; `verify.sh` scripts that test rejection must use a fresh object name and `kubectl apply --dry-run=server`.
- Controllers written in shell can use `kubectl patch --subresource=status`; the heredoc for `kubectl apply -f -` must be unquoted so variables expand.
- kind's default CNI (kindnet) **enforces NetworkPolicy** (it runs kube-network-policies); no Calico needed. After pods start, wait ~10s (DNS warm-up) before trusting a first connectivity test. Under deny-all egress, `curl -sS` shows `Resolving timed out` for names and `Connection timed out` for IPs.
- Pod Security Admission: re-applying a pod under an existing name tests the update path, not admission; use a fresh name. `kubectl apply --dry-run=server` against a PSA-enforcing namespace is a good rejection check.
- Never run `kind delete cluster` on `interview-labs` or modify it: the user may have it running with their own lab progress. Test on a separately named throwaway cluster (e.g. `il-test`) with `--kubeconfig <scratch file>` and no host port mappings (18080/18081 are used by the user's cluster).
- A ReplicaSet adopts only ownerless pods matching its selector and deletes surplus ones (a hand-made pod with a matching label gets deleted); relabelling releases a pod; `--cascade=orphan` removes owner references and a later matching RS re-adopts the same pods. Scale-down removed the newest pods first in testing.
- Extended resources (fake GPUs) are added with `kubectl patch node ... --subresource=status`; removing them later also clears `allocatable` after a few seconds.

## Remaining work
Labs 01-15 and 06a (ReplicaSets, added later; the `a` avoids renumbering the user's finished labs, namespace `lab06a`) are written and tested on kind. Lab 16 (AKS) is written but **never run**: `az` is not installed here and it needs an Azure subscription and money. Remaining:
- If the user runs lab 16 and reports errors, fix the `az` flags in `k8s-lab-16/scripts/` and the text, then mark what they confirmed.
- Optionally, when `az` is available, run lab 16 end to end in a throwaway subscription and update the README status table.
Keep the `README.md` status table in sync when any of this changes.

## Source material
The ranked topic guide is `../kubernetes-in-action-interview-guide.html`. It summarizes *Kubernetes in Action* in original wording; do not paste book text into labs.
