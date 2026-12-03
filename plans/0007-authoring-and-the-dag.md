---
title: "Plan 0007 — authoring, and one record with artifact-dag"
status: proposed 2026-12-03 — D1 to D6 wait on the operator; the pilot (step 1) runs in direction
date: 2026-12-03
---

# Plan 0007 — authoring, and one record with artifact-dag

socrates is revived as the language and the gate of Mark's record. The first
use is direction's daily journal, written directly in the notation under a
fixed set of questions; then threads.

## Why

Two things model the same idea, a typed statement that rests on others and
that a person ratifies:

- **socrates**: the language (six types, the bracket notation), the gate,
  the asymmetry (the operator writes, the model petitions), and its own store
  in `.socrates/`.
- **artifact-dag**: one Markdown file per node, a richer set of edges
  (`supports`, `contradicts`, `refines`, `supersedes`), a Datalog lint and a
  viewer. direction's `dag/` is in its format, and decision-space draws it.

direction's claims already use socrates' four role types as their `subtype`.
But every claim in direction is an agent's reading of Mark's prose: the agent
chooses which sentences are decisions, their kind, their subject and their
links, so two readings of one entry give two graphs, and each claim waits for
ratification (16 of 432 ratified on 2026-12-03).

## Decisions

**D1. The record is one store: artifact-dag's format, in the repo it is about
(direction's `dag/`).** socrates is the language and the gate in front of it;
artifact-dag is the format, the lint and the graph; decision-space is the
viewer. socrates' own `.socrates/` store is not used for Mark's record. The
two stay separate projects; neither keeps a second copy of the other's job.

**D2. What the author writes is ratified as written; a decomposition by
anyone else is proposed.** Loadout v0's rule (`add` enters ratified,
`intake` enters proposed), carried into the record: an authored file's
statements are written with `ratified: <author>, <date>`. Restating to ratify
(direction P27) remains for an agent's reading of prose.

**D3. The loadout grows relations: `against`, `supports`, `refines`,
`replaces`, beside the plain dependency.** Each maps to the artifact-dag edge
of the same meaning. A challenge becomes part of the graph, so the tension in
the record (challenges whose two ends both still hold) can be counted.

**D4. A scheme is a fixed, versioned list of questions with stable ids.**
Files are never rewritten into a new version; numbers compare by question
id, so a change to the scheme costs comparability only on the questions it
changed.

**D5. The gate checks form; meaning is proposed.** Missing done states,
dangling references, decisions resting on nothing are gate errors. A conflict
between two decisions is a judgment: a reader writes it as a statement with
an `against` link, and it lands proposed.

**D6. A proposal is adopted by the author writing it.** An agent's proposed
statements are shown in its response; the author takes one by writing it into
an authored file, which ratifies it (D2). No separate approval step.

## Steps

1. **Pilot in direction** (direction's plan `2026-12-03-structured-journal`).
   Scheme `journal/1`, the gate as direction's `bin/journal.py` (Python, as
   direction's other tools are, and because the morning task runs in a cloud
   session with no Elixir), claims written through direction's
   `bin/claims.py`. [`spec/authoring-v0.md`](../spec/authoring-v0.md) is the
   normative text; where the script and the spec differ, one has a defect.
2. **Review the pilot** with Mark, from its numbers (`bin/journal.py
   metrics`) and his account of writing it. Ratify, change or drop D1 to D6.
3. **Port the gate here**: `socrates check <file>` reads the authored form
   and runs the same codes, with direction's pilot entries as its conformance
   fixtures; `socrates export --dag` writes artifact-dag nodes. direction's
   script then calls it, and the Python gate is deleted, so there is one gate.
4. **Threads.** The same notation for Mark's decisions in a thread: he writes
   them as statements (the `log-decision` skill in agent-files), and the
   archive pass proposes the rest.
5. **Intake on the prose section.** Loadout v0's `intake` decomposes an
   entry's notes into proposed statements, as acceptance step 6
   (`operator_next_steps.md`) first runs it live.

## Not decided

- Whether a closed decision (done, dropped) gets a node in the record, so
  the viewer can show it closed. In the pilot it lives only in the authored
  files' carry answers.
- The term rule in authored files.
