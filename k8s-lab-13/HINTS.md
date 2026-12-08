# Hints

## Task 1
The delete blocks for about 30s because SIGTERM never ends the shell (PID 1 ignores signals without a handler), so the kubelet waits out the grace period and then sends SIGKILL.

## Task 2
`trap 'echo ...; exit 0' TERM` installs the handler. A loop of short sleeps lets the shell notice the signal between commands.

## Task 3
**L1.** Add up the time budget: preStop (15s) + cleanup (5s) vs `terminationGracePeriodSeconds` (10s).
**L2.** At 10s the grace period expires while preStop is still sleeping. SIGTERM is sent then, with only a very short extra window, and the 5s cleanup doesn't fit: SIGKILL.
**L3.** Set `terminationGracePeriodSeconds` larger than preStop + cleanup, with margin (for example 30).

## Task 4
Command skeleton:
```yaml
command: ["sh","-c","trap 'echo SIGTERM; exit 0' TERM; echo started; while true; do sleep 1; done"]
lifecycle:
  preStop:
    exec: {command: ["sh","-c","sleep 3"]}
```
`terminationGracePeriodSeconds` goes under the pod spec (same level as `containers`).
