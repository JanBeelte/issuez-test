# Sync benchmarks

Timing `git issue sync` against this repository's `origin`, run from the
repository root. Every script but `first-sync.sh` needs the demo data
seeded (`./seed-demo.sh`). **They all rewrite `refs/issues/*` and
`refs/milestones/*` on origin**; `first-sync.sh` leaves it freshly seeded
and synced, so run it last.

- `first-sync.sh`: the first sync of the demo data, traced, with when the
  push was sent and when the server answered.
- `push-scaling.sh`: push time for 1, 5, 15 and all refs, atomic or not.
- `parallel-push.sh [k...]`: all refs in k concurrent pushes.

Findings against Codeberg (2026-11-04, 45 refs):

- Our side of a sync takes under 1 s (0.4 to 0.7 s against a local bare
  repo). The fetch is about 1.5 s, most of it the ssh handshake.
- The push's time is the server's: everything is sent within 0.5 s, then
  Codeberg takes about 2 s per push plus 0.3 to 0.4 s per ref before it
  answers (45 refs: 13 to 19 s). Atomic or not makes no difference;
  deleting refs costs the same.
- Parallel pushes are unreliable: 4 of them took 4 s once and 12.6 s the
  next time, 6 or more get pushes rejected ("atomic transaction failed").
