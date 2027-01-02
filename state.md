---
type: handoff
updated: 2027-01-02
---

# State

> What is true now, and nothing else: no history (git has it) and no next steps (repo-template R30). `/end` rewrites this file (repo-template R30).

## Now

- socrates is one program with two sets of commands. The store commands (`init`, `add`, `intake`, `ratify`, `reject` and the rest; `spec/cli-v0.md`, plan 0001) work on a `.socrates` store. The record commands (`check`, `export`, `new`, `related`, `metrics`, `accept`, `reject`, `rule`; `spec/authoring-v0.md`, plan 0007) check authored files and write nodes into a record's `dag/`, which a `socrates.json` configures.
- `mix test`: 164 tests pass on Elixir 1.20.5 and Erlang/OTP 28. 17 of them, in `test/authored_test.exs`, are the record commands'; they call `Socrates.RecordCLI` and do not go through the command line. 49, in `test/ratified_test.exs`, are `socrates ratified`'s; each runs the command in a separate process, through the escript's entry point, in a git repository made for the test.
- From the command line, `socrates reject <id>` runs the store command and fails outside a store. `socrates rule` can reject a record's statement.
- A work review of the record commands, kept in the archive repo, found defects in them by running and reading this repo at `0c6c59e`. None is filed in `md/issues/`: the plan in the next line supersedes the commands they are in.
- The plan [`ratified-in-threads`](md/plans/2026-12-06-ratified-in-threads/ratified-in-threads.md) is accepted, and its steps 1 and 2 are done. Under it a statement enters a record only when the operator ratifies its exact words in a thread, and a script creates its file from the transcript. The record, in the archive repo's `dag/ratified/`, holds 17 definitions, each marking only its own term: thread, transcript, statement, term, claim, ratify, reject, proposed, ratified, rejected and superseded statement, record, operator, agent, turn, rule and definition. Section 2 of `docs/06-ratifying-in-threads.md` gives them word for word. No rule is ratified yet.
- The form of the ratify line and of a labelled sentence is [`spec/ratify-v0.md`](spec/ratify-v0.md), approved by the operator, with the agent's recommendation on each of its five questions and four additions. The script is `socrates ratified` (`lib/socrates/ratified.ex`). It reads only a transcript whose turns match the `- turns: sha256:` checksum that agent-files' export script writes. It writes the record's statement files, and one proposal file per sentence left open, in dated folders. The operator files his own words as a proposal with `propose`; a labelled sentence may carry `found in` (where it was decided, when not where it is shown: an earlier thread's line, or quoted words from earlier in the same thread) and `reshows` (the proposal it shows again, which it then replaces); a proposal whose exact words are in the record is taken out. [`docs/06-ratifying-in-threads.md`](docs/06-ratifying-in-threads.md) explains all of it from the ground up, with two sample threads run end to end.
- The plan [`openspec-layer`](md/plans/2026-12-12-openspec-layer/openspec-layer.md) is proposed, not accepted: OpenSpec as the workflow and the ledger of behaviour, socrates beneath its drafts, a trace check between them. Nothing in it is built.
- The record commands of plan 0007 are superseded by the plan, and stay in the program, unchanged.
- The repo is laid out from repo-template in part: the root files and `md/` with its six folders exist, and the older documents are in `spec/`, `plans/`, `docs/` and `canon/` at the root. repo-template's layout check reports two things: `prompt.md` at the root, and no `md/governance/ARCHITECTURE.md`.
- The plan [`run-the-loop-on-real-prose`](md/plans/2026-08-05-run-the-loop-on-real-prose/run-the-loop-on-real-prose.md) is proposed, not accepted: an agent's advice to run the store commands' loop live on real prose. It was `operator_next_steps.md` at the root. None of it has been done, and its steps are in an issue that waits on the operator, whose first step is whether it is still to be done.
- git: committed and pushed to `main`.

## Environment facts

- Build: `mix deps.get && MIX_ENV=prod mix escript.build` writes `./socrates`. It needs Elixir 1.18 or later on Erlang/OTP 27 or later; the built file needs only Erlang.
- A cloud session has no Elixir. The prebuilt Erlang/OTP and Elixir archives from builds.hex.pm run there without a system install.
- The record commands order a day's files by the commit that first added each, so they need the repo's history: in a shallow clone the order falls back to the files' names.
- `mix hex.audit` reports an advisory on `mint` 1.9.3, which `intake` uses to reach the model.
