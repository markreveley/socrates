---
type: handoff
updated: 2026-12-06
---

# State

> What is true now, and nothing else: no history (git has it) and no next steps (`next.md`). `/end` rewrites this file (repo-template R30).

## Now

- socrates is one program with two sets of commands. The store commands (`init`, `add`, `intake`, `ratify`, `reject` and the rest; `spec/cli-v0.md`, plan 0001) work on a `.socrates` store. The record commands (`check`, `export`, `new`, `related`, `metrics`, `accept`, `reject`, `rule`; `spec/authoring-v0.md`, plan 0007) check authored files and write nodes into a record's `dag/`, which a `socrates.json` configures.
- `mix test`: 115 tests pass on Elixir 1.20.5 and Erlang/OTP 28. 17 of them, in `test/authored_test.exs`, are the record commands'; they call `Socrates.RecordCLI` and do not go through the command line.
- From the command line, `socrates reject <id>` runs the store command and fails outside a store. `socrates rule` can reject a record's statement.
- A work review of the record commands, kept in the archive repo, found defects in them by running and reading this repo at `0c6c59e`. None is filed in `md/issues/`: the plan in the next line supersedes the commands they are in.
- The plan [`ratified-in-threads`](md/plans/2026-12-06-ratified-in-threads/ratified-in-threads.md) is accepted and not built. Under it a statement enters a record only when the operator ratifies its exact words in a thread, and a script creates its file from the transcript. Nothing is ratified under it yet. The record commands stay as they are until it is built.
- The repo is laid out from repo-template in part: the root files and `md/` with its six folders exist, and the older documents are in `spec/`, `plans/`, `docs/` and `canon/` at the root. repo-template's layout check reports two things: `operator_next_steps.md` at the root, and no `md/governance/ARCHITECTURE.md`.
- `operator_next_steps.md` is an advisory list for running the store commands on real prose. It is not the next list.
- git: committed and pushed to `main`.

## Environment facts

- Build: `mix deps.get && MIX_ENV=prod mix escript.build` writes `./socrates`. It needs Elixir 1.18 or later on Erlang/OTP 27 or later; the built file needs only Erlang.
- A cloud session has no Elixir. The prebuilt Erlang/OTP and Elixir archives from builds.hex.pm run there without a system install.
- The record commands order a day's files by the commit that first added each, so they need the repo's history: in a shallow clone the order falls back to the files' names.
- `mix hex.audit` reports an advisory on `mint` 1.9.3, which `intake` uses to reach the model.
