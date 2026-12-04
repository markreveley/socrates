---
type: handoff
updated: 2026-12-04
---

# Next

> The ordered list of what's next, and nothing else. The plans behind it are [plan 0007](plans/0007-authoring-and-the-dag.md) and [plan 0008](plans/0008-definitions-and-subjects.md). `operator_next_steps.md` is the older advisory list from August, for the loadout loop on prose; it is not this list.

1. **(operator)** Rule on [plan 0008](plans/0008-definitions-and-subjects.md): your proposal that what a node is filed under be called a subject, by splitting artifact-dag's `definition` type (a) or renaming it (b), and whether the gate enforces an order among terms (D2). It changes how `socrates export` writes defs, so it comes before the test.
2. **(agent)** Carry out what was ruled on, in the repos plan 0008's step 2 names.
3. **(operator)** Build socrates on your Mac and test it on direction. It needs Erlang/OTP 27 or later and Elixir 1.18 or later. In this repo run `mix escript.build`, then from direction's root:
   - `socrates new > YYYY/MM/YYYY-MM-DD/journal/YYYY-MM-DD-daily.md`, and answer the questions;
   - `socrates check <the entry>` until it passes;
   - commit, `socrates export`, commit `dag/` and push.

   A statement says what it is about with terms in its body, `*stratta*`, each with a def in `dag/definitions/` or in the entry (plan 0007, D12). Say what the gate got wrong.
4. **(agent)** Once the test passes, have the morning task and an archive write their first proposals files under the new rules (direction's `_scheduled/init-new-day.md`, agent-files' `archive-thread`), and check them with `socrates check`.
