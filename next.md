---
type: handoff
updated: 2026-12-04
---

# Next

> The ordered list of what's next, and nothing else. The plan behind it is [plan 0007](plans/0007-authoring-and-the-dag.md). `operator_next_steps.md` is the older advisory list from August, for the loadout loop on prose; it is not this list.

1. **(operator, with agent)** Decide what `def` means. In loadout v0 a `def` is a definitional statement: `[def_1] *term* : what it means`, a glossary entry other statements rest on, and the term rule ties a `*term*` in a body to its def. The authoring spec (December 3) also made a def the **subject** of a statement: `on: stratta` must name a def, and socrates writes it as `subject: def:stratta`. That came from direction's claims layer, where artifact-dag's definition nodes were used as subjects, and it is why agents wrote defs as labels (`emotional-stability`, `analysis-ban`). The options, discussed in the thread that built the gate:
   - **(a) def stays definitional, and subjects come from terms.** A statement is about the terms it uses: `*stratta*` in its body, which the term rule checks and export writes as a `uses` edge. `on:` is dropped. Narrow subjects (D7) become narrow terms, a def that `refines` another.
   - **(b) def stays definitional, and a subject is something else:** a field naming a line of work or a topic, not a statement, checked against a list in `socrates.json`.
   - **(c) Keep the present model:** a subject is a def.

   The agent recommends (a). Whatever is chosen changes `spec/authoring-v0.md`, the gate, plan 0007 (D7, D11) and direction's subjects plan.
2. **(agent)** Carry out step 1's decision in the spec, the gate and the tests, and say what it changes in direction.
3. **(operator)** Build socrates on your Mac and test it on direction. It needs Erlang/OTP 27 or later and Elixir 1.18 or later. In this repo run `mix escript.build`, then from direction's root:
   - `socrates new > YYYY/MM/YYYY-MM-DD/journal/YYYY-MM-DD-daily.md`, and answer the questions;
   - `socrates check <the entry>` until it passes;
   - commit, `socrates export`, commit `dag/` and push.

   Say what the gate got wrong. Doing step 1 first means testing the model you will keep.
4. **(agent)** Once the test passes, have the morning task and an archive write their first proposals files under the new rules (direction's `_scheduled/init-new-day.md`, agent-files' `archive-thread`), and check them with `socrates check`.
