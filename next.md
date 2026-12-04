---
type: handoff
updated: 2026-12-04
---

# Next

> The ordered list of what's next, and nothing else. The plan behind it is [plan 0007](plans/0007-authoring-and-the-dag.md). `operator_next_steps.md` is the older advisory list from August, for the loadout loop on prose; it is not this list.

1. **(operator)** Build socrates on your Mac and test it on direction. It needs Erlang/OTP 27 or later and Elixir 1.18 or later. In this repo run `mix escript.build`, then from direction's root:
   - `socrates new > YYYY/MM/YYYY-MM-DD/journal/YYYY-MM-DD-daily.md`, and answer the questions;
   - `socrates check <the entry>` until it passes;
   - commit, `socrates export`, commit `dag/` and push.

   A statement says what it is about with terms in its body, `*stratta*`, each with a def in `dag/definitions/` or in the entry (plan 0007, D12). Say what the gate got wrong.
2. **(agent)** Once the test passes, have the morning task and an archive write their first proposals files under the new rules (direction's `_scheduled/init-new-day.md`, agent-files' `archive-thread`), and check them with `socrates check`.
