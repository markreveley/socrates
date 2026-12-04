---
title: "Plan 0008 — socrates owns the types, each repo keeps its own record, and an order among terms"
status: proposed 2026-12-04 — D1 and D2 are the operator's proposals, D4 his ruling; D1 to D3 wait on his ruling
date: 2026-12-04
---

# Plan 0008 — socrates owns the types, each repo keeps its own record, and an order among terms

Plan 0007's D12 settled what a def is in the language: a definitional
statement, `[def_1] *term* : what it means`, and a statement is about the
terms it uses. The language is fixed, but the store is not. `socrates
export` writes a def as an artifact-dag `definition` node, and in
artifact-dag that node type does two jobs. This plan started as a rename of
that type (the operator's proposal, 2026-12-04: "rename DAG definitions to
something like subject or topic"); reading why the overload happened turned
it into a larger question, which the operator then asked: does artifact-dag
need types of its own at all?

## What is true today

- **artifact-dag's `definition` does two jobs.** It is a term and its
  meaning: artifact-dag matches a definition's title in other nodes' text
  (`src/facts.js`, `termForms`), finds a narrower definition by its title,
  and builds glossaries from definitions (`bin/dag-to-glossary.js`). It is
  also something filed under: a resource is "filed under the definitions it
  is about" through `topics` (artifact-dag's README; lint rule
  `topic_not_definition`).
- **Both uses are live.** The bookmarks repo's `topics/` are 50 definition
  nodes used as topics. direction's claims layer (November 30) used
  definitions as each claim's `subject:`, and agents wrote 34 of them as
  labels (`analysis-ban`, `emotional-stability`).
- **socrates joined its def to that type on the shared name** (2026-12-03),
  and plan 0007 D7 was ratified in the words "a narrow subject is a def that
  refines another def". D12 fixed the language; defs are still written into
  `dag/definitions/` beside the 34 labels.
- **socrates and artifact-dag overlap in three places:** node types
  (artifact-dag's definition, claim and resource, against socrates' six
  types and its relations), checking (artifact-dag's lint, against the
  gate) and viewing (artifact-dag's viewer, against decision-space's).
- **The record lives in direction.** Every node `socrates export` writes
  goes into direction's `dag/`, including decisions about socrates itself
  (the thread of 2026-12-03 wrote twelve, all about socrates, stratta or
  direction, into direction).

## Decisions

**D1. socrates owns every node type; artifact-dag holds none.** *The
operator's proposal, 2026-12-04: "artifact DAG is really more of a
presentation layer and calibration mechanism to accept Socrates nodes and
visualize them … In a perfect world, I would see us reducing artifact DAG to
only what does not overlap with Socrates." Agreed by the agent; it replaces
this plan's first D1, a split or rename of the `definition` type, with the
operator's agreement.* artifact-dag keeps what socrates does not do: the
file format and parser, the Datalog lint over the whole graph, the viewer
builder and the glossary builder, all reading socrates' types. What
artifact-dag's own types become:

| artifact-dag today | under D1 |
|---|---|
| `definition`, as a term and its meaning | a socrates `def` |
| `definition`, as something filed under | nothing: a statement is about the terms it uses (plan 0007, D12) |
| `claim` | one of socrates' six types |
| `resource` (an outside page) | a socrates `ref`, its `at:` the URL; its topics are the terms its body uses |

The decision is the principle; how the format, the lint and the viewer
change is artifact-dag's own plan, written once this is ruled on.

**D2. A repo's decisions are nodes in its own record.** *The operator's
proposal, 2026-12-04: "whatever the primary location is for decision nodes
written in Socrates should be pointed to by plans within the same repo."* A
repo whose decisions are recorded has its own `socrates.json` and `dag/`,
and its plans and `ARCHITECTURE.md` point at nodes there (repo-template's
plan `2026-12-04-decisions-in-the-record`). socrates' own decisions move
out of direction's `dag/` into socrates' own record. The twelve decisions
of the 2026-12-03 thread are proposals no one has accepted, so moving them
changes nothing ratified.

The open part is a decision made outside the repo it is about. Two cases
happen today:

- **A journal entry.** Mark writes his daily journal in direction, and a
  decision in it can be about socrates or stratta.
- **A thread.** Threads are archived in direction, and a thread's
  decisions can be about several repos, as the 2026-12-03 thread's were.

*Agent's recommendation:* an authored file stays where it is written, and
its nodes go to that repo's record: a journal entry is Mark's and stays
whole in direction. A thread's proposals file is written by the agent, so
the archive writes one proposals file per repo the decisions concern, into
that repo. A repo's plan points at its own nodes; a decision of Mark's
journal about a repo is named there by its id, as text, until he restates
it in the repo or accepts the archive's rendering of it.

**D3. Is there an order among terms, and is it enforced?** *Moved here
from direction's definitions plan, Q2, by the operator, 2026-12-04.*
`refines` already gives an order: *stratta verification* refines *stratta*.
Options: leave it to use (a narrow term refines a broad one where it
matters, as D7 needs); or fix a set of root terms and have the gate refuse
a def that does not refine its way up to one.

*Agent's recommendation:* leave it to use for now, and look again after a
week of entries, from what got defined. If roots are wanted, they are
named by each record (`socrates.json`), not by socrates, since each record
has its own lines of work.

**D4. The bookmarks repo migrates last.** *The operator's ruling,
2026-12-04: "isolate that since it's functioning now and consider that to be
one of the last things to migrate. But we should get a working version of
Socrates DAG integration going before we approach that."* Its topics and
pages stay artifact-dag nodes, and its page keeps working, until socrates
writes a working record (direction's journal, then socrates' own) and
artifact-dag reads socrates' types.

## Steps

1. **(operator)** Rule on D1, D2 (and its open part) and D3.
2. **(agent)** Bring socrates onto repo-template (`/client-sync`), with
   repo-template's decisions-in-the-record plan as ruled.
3. **(agent)** socrates' own record: `socrates.json` and `dag/` here, the
   decisions about socrates moved from direction's `dag/`, and plan 0007
   and `ARCHITECTURE.md` pointing at them.
4. **(agent)** artifact-dag's plan for D1, in artifact-dag; then export,
   spec and tests here, direction's `dag/` (SCHEMA §9) and decision-space's
   viewer. The bookmarks repo last (D4).
