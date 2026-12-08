---
type: handoff
updated: 2026-12-08
---

# Next

> The ordered list of what's next, and nothing else. What is true now is in `state.md`. The first open step is mirrored in the archive repo's repo manifest: change this file with `/update-next`, or run it after a hand edit (repo-template R30). A step names an analysis in the archive repo at most in words, never by link (repo-template R40).

1. **(operator, with an agent)** Ratify the first statements in a thread (the plan's step 3): the definitions it lists, then its D1 to D9 as rules, then how a REJECT is answered. The first statements are definitions that mark only their own term. Proposals already filed in the archive repo's `dag/proposed/` (among them "No two statements in the record make the same claim") are shown again with `reshows`. The forms are in `spec/ratify-v0.md`. The record in the archive repo is its `dag/ratified/`, and its rules (POLICY P25 to P28, PROCEDURE PROC-5) say how a thread ends: the thread is archived with `archive-thread`'s script, so its transcript carries the checksum, and an agent runs `socrates ratified --record dag/ratified --proposed dag/proposed <the transcript>` there and commits what it writes. `legalredline-pro`, which the operator had ratified under the earlier commands, is among the nodes kept outside the record and is ratified again if wanted.
2. **(agent)** Finish making this repo a client of repo-template. The root files and `md/` with its six folders exist; `/check-layout` lists what is left:
   - Place the documents that are still at the root under `md/`, or list one in `AGENTS.md` as an exception where it should stay, and repoint the links to them: `plans/` (with dated names, as `md/plans/` asks), `docs/`, `spec/`, `canon/` and `operator_next_steps.md`. Ask the operator where `spec/` and `canon/` go before moving them.
   - Write `md/governance/ARCHITECTURE.md`, sections 1 to 4, from `README.md` and `docs/02-architecture.md` (repo-template R37). Its decisions section holds the plan's D1 to D9 until they are statements in the record.
   - Give `README.md` a table of what is where.
   - The plans, the spec, `README.md` and the older documents name repos that are private (repo-template R23). Ask the operator which names may stay in a public repo.
3. **(operator)** Decide what becomes of plans 0007 and 0008 (the plan's step 5): the journal scheme, a record for each repo, and which program owns the node types. Until then nothing in them is carried out. The next steps of repo-template, artifact-dag and the viewer's repo that ask for rulings under plan 0008, or wait on the earlier commands, are corrected when this is decided.
