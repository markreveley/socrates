# socrates: working rules

Rules for any agent (Claude Code, Codex, Gemini and others) and for people. The rules every repo shares are in [repo-template's README](https://github.com/markreveley/repo-template#the-rules); this file adds the repo's own. `CLAUDE.md` imports this file and adds nothing. It holds only the rules in force, with their reasons: no state, no next steps and no history (repo-template R32).

## Read first

1. `README.md`: what the repo is, how to build and use it, and its plans.
2. `state.md` (what is true now): where the last thread stopped. `/start` reads it; `/end` rewrites it. What to work on comes from the operator's matters, which `/start` reads, and then from the open issues in `md/issues/`, not from reading other documents. The repo keeps no list of next steps (repo-template R30).
3. `spec/authoring-v0.md` before changing the record commands (`check`, `export`, `new`, `related`, `metrics`, `accept`, `reject`, `rule`) or what an authored file may hold. `spec/cli-v0.md` and `spec/loadout-v0.md` before changing the store commands. The repo has no governing documents in `md/governance/` yet.

## Where things are

- `lib/socrates/`: the program. `cli.ex` is the entry point and the store commands; `record.ex`, `record_cli.ex`, `authored.ex` and `scheme.ex` are the record commands and the gate for authored files.
- `schemes/`: the schemes an authored file can follow, as data.
- `test/`: the tests; `test/authored_test.exs` is the record commands'.
- `spec/`, `plans/`, `docs/`, `canon/`: the repo's documents, at the root, where they were before the repo was laid out from repo-template.
- `md/`: where the repo's documents go. `md/README.md` lists the folders; each folder's README says what is in it here and links to repo-template's rules for it.
- `LOCAL.md` (git-ignored): names of private projects, local paths, and anything else that stays on one machine. This repo is public; name no private project in any tracked file.

## Working

- Commit and push straight to `main`, without asking (repo-template R29).
- Before changing a contract, check who reads it. The notation and the gate's codes (`spec/authoring-v0.md`), `socrates.json`, the node files `export` writes and the rulings file `rule` reads are read by every record written with socrates and by whatever views those records.
- Tests: `mix test`. Run them before pushing.
- Archive repo: named in `LOCAL.md` (repo-template R39). Threads are archived there with `/archive-thread`, not kept in this repo (repo-template R21).
- An analysis (findings and recommendations) is written in the archive repo, not in this repo, and names the commit it read here (repo-template R34). Plans, issues, audits and test reports stay here.
- No tracked file here links into the archive repo; it links here (repo-template R40). The analysis, thread and ratified statements behind a decision, plan or change are listed there, and the agent that writes one adds its entry there (repo-template R41).

## This repo's own rules

- `canon/` holds the operator's words, verbatim. The text inside the rules of a canon file is never normalized, condensed, re-wrapped or repaired; each file says so. It is the source the rest is checked against.
- `docs/` explains and decides nothing: `canon/`, `plans/` and `spec/` win on any conflict (`docs/README.md`).

## Exceptions to repo-template

None. A departure from one of repo-template's rules is listed here, one bullet each, opening with the rule (`- R3: ...`), then what the repo does instead and why (repo-template R38).
