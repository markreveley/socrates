---
type: handoff
updated: 2026-12-04
---

# Next

> The ordered list of what's next, and nothing else. The plans behind it are [plan 0007](plans/0007-authoring-and-the-dag.md) and [plan 0008](plans/0008-types-and-records.md). `operator_next_steps.md` is the older advisory list from August, for the loadout loop on prose; it is not this list.

1. **(operator)** Rule on [plan 0008](plans/0008-types-and-records.md) D1 to D3: socrates owns every node type and artifact-dag is reduced to format, lint and views (D1); each repo's decisions are nodes in its own record, with the open case of a decision made outside the repo it is about (D2); and whether an order among terms is enforced (D3). In the same sitting, rule on repo-template's plan `2026-12-04-decisions-in-the-record` (a decision in a plan or `ARCHITECTURE.md` is a pointer to its node), which D2 goes with; it is in repo-template's `next.md`.
2. **(operator)** Build socrates on your Mac and test it on direction. It needs Erlang/OTP 27 or later and Elixir 1.18 or later. In this repo run `mix escript.build`, then from direction's root:
   - `socrates new > YYYY/MM/YYYY-MM-DD/journal/YYYY-MM-DD-daily.md`, and answer the questions;
   - `socrates check <the entry>` until it passes;
   - commit, `socrates export`, commit `dag/` and push.

   A statement says what it is about with terms in its body, `*stratta*`, each with a def in `dag/definitions/` or in the entry (plan 0007, D12). Say what the gate got wrong. This does not wait on step 1: nodes written now move with plan 0008 when it is carried out.
3. **(agent)** Bring this repo onto repo-template with `/client-sync`, under repo-template's rulings from step 1. It has no `ARCHITECTURE.md` today, so plan 0007's ratified decisions exist only in the plan.
4. **(agent)** This repo's own record (plan 0008, step 3): `socrates.json` and `dag/`, the decisions about socrates moved from direction's `dag/`, and plan 0007 and `ARCHITECTURE.md` pointing at them.
5. **(agent)** Carry out plan 0008 D1 as ruled (its step 4): artifact-dag's own plan first, then export, spec and tests here. The bookmarks repo last (D4).
6. **(agent)** Once the test passes, have the morning task and an archive write their first proposals files under the new rules (direction's `_scheduled/init-new-day.md`, agent-files' `archive-thread`), and check them with `socrates check`.
