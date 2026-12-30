---
type: handoff
updated: 2026-12-30
---

# Next

> The ordered list of what's next, and nothing else. What is true now is in `state.md`. The first open step is mirrored in the archive repo's repo manifest: change this file with `/update-next`, or run it after a hand edit (repo-template R30). A step names an analysis in the archive repo at most in words, never by link (repo-template R40).

1. **(operator, with an agent)** Ratify the rest of the first statements in a thread (the plan's step 3). Start the thread with [`prompt.md`](prompt.md). The definitions are ratified; what is left are rules, which may mark only terms the record defines. The forms are in `spec/ratify-v0.md`, and `docs/06-ratifying-in-threads.md` explains them with examples. In groups, each followed by the ratify line to write:
   - the plan's D1 to D9 as rules, and the archive repo's rules for the record (its POLICY P25 to P28, PROCEDURE PROC-5), among them two the operator has asked for: ratifications are read only from a transcript whose checksum matches its turns; a ratification the script refuses does not count as one;
   - the proposed statement "No two statements in the record make the same claim", shown again with `reshows` as three rules: the intent; the script refusing a repeat of a ratified statement's exact words and type, unless it supersedes it; a review agent showing pairs that make the same claim, for the operator to rule on;
   - supersession, as the spec's section 7 sets it.

   The record is the archive repo's `dag/ratified/`. The thread ends as its rules say: it is archived with `archive-thread`'s script, so its transcript carries the checksum, and an agent runs `socrates ratified --record dag/ratified --proposed dag/proposed <the transcript>` there and commits what it writes. `legalredline-pro`, which the operator had ratified under the earlier commands, is among the nodes kept outside the record and is ratified again if wanted.
2. **(operator)** Accept, amend or drop the plan [`openspec-layer`](md/plans/2026-12-12-openspec-layer/openspec-layer.md): socrates beneath OpenSpec's drafts, with OpenSpec as the workflow and the ledger of behaviour and changes composed from ratified statements. If accepted, its next step is a trial by hand on one small change (its step 2), and its questions Q1 to Q6 follow from the trial. Its analysis is the socrates-openspec analysis in the archive repo.
3. **(agent)** Once step 1 has ratified the supersession rules, build them in `socrates ratified` as ratified (the spec's section 7 has the form): the `supersedes` clause, the superseded file leaving the record's folder, the list of statements resting on a superseded one or marking its term, and the repeat refusal with its exemption, if that rule is ratified too. Then move section 7's text into the spec's body and section 10 of `docs/06` into its other sections.
4. **(agent)** Finish making this repo a client of repo-template. The root files and `md/` with its six folders exist; `/check-layout` lists what is left:
   - Place the documents that are still at the root under `md/`, or list one in `AGENTS.md` as an exception where it should stay, and repoint the links to them: `plans/` (with dated names, as `md/plans/` asks), `docs/`, `spec/`, `canon/` and `operator_next_steps.md`. Ask the operator where `spec/` and `canon/` go before moving them.
   - Write `md/governance/ARCHITECTURE.md`, sections 1 to 4, from `README.md` and `docs/02-architecture.md` (repo-template R37). Its decisions section holds the plan's D1 to D9 until they are statements in the record.
   - Give `README.md` a table of what is where.
   - The plans, the spec, `README.md` and the older documents name repos that are private (repo-template R23). Ask the operator which names may stay in a public repo.
5. **(operator)** Decide what becomes of plans 0007 and 0008 (the plan's step 5; if `openspec-layer` is accepted, its Q5 decides this with it): the journal scheme, a record for each repo, and which program owns the node types. Until then nothing in them is carried out. The next steps of repo-template, artifact-dag and the viewer's repo that ask for rulings under plan 0008, or wait on the earlier commands, are corrected when this is decided.
