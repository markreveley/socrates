# Plan: socrates as the layer beneath OpenSpec's drafts

> Status: proposed · 2026-12-12

socrates stops building a spec format, a change workflow and a ledger of its own, and uses [OpenSpec](https://github.com/Fission-AI/OpenSpec) for them. What socrates keeps is the part OpenSpec does not have: a decision enters only when the operator ratifies its exact words, one sentence at a time, in a thread. An OpenSpec change is then composed from those ratified sentences, instead of being written first and approved whole.

It builds on [ratified-in-threads](../2026-12-06-ratified-in-threads/ratified-in-threads.md) and changes none of it: its D1 to D7, [`spec/ratify-v0.md`](../../../spec/ratify-v0.md) and `socrates ratified` stay as they are. It takes the place of the composition in [plan 0003](../../../plans/0003-composition-and-measurement.md), in OpenSpec's terms.

## Why this exists

- The operator does not want to establish a new way of working. He wants the best one, whether it is his tools or someone else's. If OpenSpec gains momentum, a second system that does the same job is a cost with no return.
- Much of what socrates was building OpenSpec already has: a ledger of agreed behavior in git, proposals kept apart from it until accepted, history that is never deleted, RFC 2119 words, a structural validator, and workflows that run in the same agent sessions.
- OpenSpec's review is of a whole draft at once: the agent shows the proposal and asks whether it captures the intent. That is the unit of review socrates was made to replace (`docs/01-purpose.md`, "Why the usual answers don't fit"). Ratifying sentences before the draft exists moves the reading to where it can be done.

## The design

- **D1. OpenSpec is the workflow and the ledger of behavior.** Proposal, design, tasks, delta specs, `validate` and `archive` are OpenSpec's. socrates builds no second form of any of them.
- **D2. The socrates record is the ledger of decisions.** It holds what the operator ratified, the exact words, who worded them and the line of the thread they came from (ratified-in-threads D3). OpenSpec's `specs/` says what the system does now; the record says who decided each part of it, and where.
- **D3. socrates sits beneath the draft.** A requirement's rule is ratified in a thread before any draft holds it. The draft is composed from ratified statements; it is not decomposed after it is written.
- **D4. Every requirement cites the statement it carries.** Its rule sentence is that statement's exact words, and the requirement names the statement's id. The form of the citation is question Q2.
- **D5. What was not ratified is marked.** Requirement names, scenarios, connecting text, `proposal.md`, `design.md` and `tasks.md` are the agent's unless they cite a statement. Approving a draft is then two small acts: checking that it was assembled from the cited statements, and reading the marked part.
- **D6. A script enforces D4 and D5, not an agent.** The trace check reads the change (`openspec show <change> --json`) and the record, and fails when a requirement cites no id, cites an id that is not in the record or is superseded, or holds words other than the cited statement's. It runs before a change is archived, in CI or a pre-commit hook. OpenSpec's lifecycle hooks (`change.archive.before`) only name an action for the agent to carry out, so a hook reminds and the check enforces.
- **D7. A change to a ratified requirement is a new ratified statement.** It supersedes the old one in the record (ratified-in-threads D6, the form in `spec/ratify-v0.md` section 7), and the delta's `MODIFIED` or `REMOVED` section cites it. The trace check accepts a `MODIFIED` requirement only when its new id supersedes the id the requirement cited before.
- **D8. Definitions are not requirements.** A ratified definition goes to one glossary the trace check also reads, so a term a requirement marks (`*term*`) resolves. Where the glossary lives is question Q3.

## What changes in socrates

- **Kept:** ratified-in-threads, `spec/ratify-v0.md` and `socrates ratified`. The thread stays the only way in.
- **Added:**
  - the trace check, as a command of the program (`socrates trace <change>`), with tests that run it from the command line (ratified-in-threads, Conditions);
  - an OpenSpec custom schema, kept in this repo for a project to copy into `openspec/schemas/`, whose `specs` step tells the agent to compose requirements only from ratified ids and to mark everything else (D5);
  - a lifecycle trigger for `change.archive.before` that names the trace check.
- **Not built:** plan 0003's `re-prose` and patches, as far as they compose a spec; OpenSpec does that here. What plan 0003 measures (audit, roundtrip) is left to question Q5.
- **Undecided:** the store commands of plan 0001 and loadout v0's six types, which reason about more than software (Q5); plans 0007 and 0008, already waiting on ratified-in-threads step 5.

## Questions for the operator

- **Q1. Scenarios.** Are they ratified too, or agent-written and marked under D5? Ratifying them means a new form in `spec/ratify-v0.md`: OpenSpec writes scenario steps in bold (`- **WHEN**`), and a labelled sentence may hold no `**` and no backtick. Recommendation: agent-written and marked, until the trial shows they need ratifying.
- **Q2. The citation's form.** For example, a last line in the requirement's body, `Ratified: <id>`, or the id in the requirement's name. It has to survive OpenSpec's validator and its archive merge.
- **Q3. The glossary.** A file beside `openspec/specs/` that OpenSpec does not read, or a spec of its own. A spec of its own has to meet OpenSpec's form (each requirement holds SHALL or MUST and at least one scenario), which a definition does not.
- **Q4. Rules that say only MAY.** OpenSpec's validator warns on a requirement with neither SHALL nor MUST, and `--strict` fails it. Either such rules are written another way, or the project validates without `--strict`.
- **Q5. What stays of socrates outside software.** The store commands, `intake`, the six types, and plan 0003's measurements and plan 0006's canary. OpenSpec has no use for reasoning about anything but a system's behavior; these are kept as their own tool, or frozen.
- **Q6. Where the record lives.** The archive repo's `dag/ratified/`, one record for every project (item 1 of [the issue on the first rules](../../issues/2027-01-01-ratify-the-first-rules.md)), or a record in each project beside its `openspec/`. The trace check needs to read it from the project.

## Steps

1. **(operator)** Accept, amend or drop this plan.
2. **(operator, with an agent)** Try it by hand on one small change, with no new code: ratify five or so rules in a thread; have an agent assemble an OpenSpec delta that cites their ids and marks the rest; judge whether approving it felt like a check rather than a read. The result is written up in the archive repo.
3. **(operator)** Answer Q1 to Q4 and Q6 from what the trial showed.
4. **(agent)** Build the trace check (D6) against those answers, each check with a test shown failing first.
5. **(agent)** Write the custom schema and the lifecycle trigger, and walk one change through them end to end.
6. **(agent)** Once supersession is built in `socrates ratified` (item 2 of [the issue on the first rules](../../issues/2027-01-01-ratify-the-first-rules.md)), let the trace check accept `MODIFIED` and `REMOVED` as D7 sets.
7. **(operator)** Answer Q5, and with it decide plans 0003, 0006, 0007 and 0008 and the store commands. Then the repo's layout and `README.md` follow.

Item 1 of [the issue on the first rules](../../issues/2027-01-01-ratify-the-first-rules.md), ratifying them, comes first either way: what it ratifies is the material this plan composes from.

## Not in this plan

- A fork of OpenSpec, or changes to it. Proposing per-sentence review to OpenSpec itself is left until the trial has shown whether it works.
- Any change to how a statement is ratified.
