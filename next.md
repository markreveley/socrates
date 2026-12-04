---
type: handoff
updated: 2026-12-04
---

# Next

> The ordered list of what's next, and nothing else. What is true now is in `state.md`. The first open step is mirrored in the archive repo's repo manifest: change this file with `/update-next`, or run it after a hand edit (repo-template R30). A step names an analysis in the archive repo at most in words, never by link (repo-template R40).

1. **(operator)** Rule on [plan 0008](plans/0008-types-and-records.md) D1 to D3: socrates owns every node type and artifact-dag is reduced to format, lint and views (D1); each repo's decisions are nodes in its own record, with the open case of a decision made outside the repo it is about (D2); and whether an order among terms is enforced (D3). In the same sitting, rule on repo-template's plan `2026-12-04-decisions-in-the-record` (a decision in a plan or `ARCHITECTURE.md` is a pointer to its node), which D2 goes with; it is in repo-template's `next.md`.
2. **(operator)** Build socrates on your Mac and test it on direction. It needs Erlang/OTP 27 or later and Elixir 1.18 or later. In this repo run `mix escript.build`, then from direction's root:
   - `socrates new > YYYY/MM/YYYY-MM-DD/journal/YYYY-MM-DD-daily.md`, and answer the questions;
   - `socrates check <the entry>` until it passes;
   - commit, `socrates export`, commit `dag/` and push.

   A statement says what it is about with terms in its body, `*stratta*`, each with a def in `dag/definitions/` or in the entry (plan 0007, D12). Say what the gate got wrong. This does not wait on step 1: nodes written now move with plan 0008 when it is carried out.
3. **(agent)** Finish making this repo a client of repo-template. The root files and `md/` with its six folders exist; `/check-layout` lists what is left. Does not wait on step 1, except where it says so:
   - Place the documents that are still at the root under `md/`, or list one in `AGENTS.md` as an exception where it should stay, and repoint the links to them: `plans/` (with dated names, as `md/plans/` asks), `docs/`, `spec/`, `canon/` and `operator_next_steps.md`. Ask the operator where `spec/` and `canon/` go before moving them.
   - Write `md/governance/ARCHITECTURE.md`, sections 1 to 4, from `README.md` and `docs/02-architecture.md` (repo-template R37). Its decisions section waits on step 1: plan 0007's decisions exist only in the plan.
   - Give `README.md` a table of what is where.
   - The plans, the spec, `README.md` and this file name repos that are private (repo-template R23). Ask the operator which names may stay in a public repo.
4. **(agent)** This repo's own record (plan 0008, step 3): `socrates.json` and `dag/`, the decisions about socrates moved from direction's `dag/`, and plan 0007 and `ARCHITECTURE.md` pointing at them.
5. **(agent)** Carry out plan 0008 D1 as ruled (its step 4): artifact-dag's own plan first, then export, spec and tests here. The bookmarks repo last (D4).
6. **(agent)** Once the test passes, have the morning task and an archive write their first proposals files under the new rules (direction's `_scheduled/init-new-day.md`, agent-files' `archive-thread`), and check them with `socrates check`.
