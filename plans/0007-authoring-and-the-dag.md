---
title: "Plan 0007 — authoring, and one record with artifact-dag"
status: in force 2026-12-04 — the operator chose the full move (D9) and ratified D7, D8, D10 and D12; the gate is built here (step 3 done)
date: 2026-12-03
---

# Plan 0007 — authoring, and one record with artifact-dag

socrates is revived as the language and the gate of Mark's record. The first
use is direction's daily journal, written directly in the notation under a
fixed set of questions; then threads, specs and any other authored file.

## Why

Two things model the same idea, a typed statement that rests on others and
that a person ratifies:

- **socrates**: the language (six types, the bracket notation), the gate,
  the asymmetry (the operator writes, the model petitions), and its own store
  in `.socrates/`.
- **artifact-dag**: one Markdown file per node, a richer set of edges
  (`supports`, `contradicts`, `refines`, `supersedes`), a Datalog lint and a
  viewer. direction's `dag/` is in its format, and decision-space draws it.

Until now every claim in direction was an agent's reading of Mark's prose:
the agent chose which sentences are decisions, their kind, their subject and
their links, so two readings of one entry gave two graphs, and each claim
waited for ratification (16 of 432 ratified on 2026-12-03).

## Decisions

**D1. The record is one store: artifact-dag's format, in the repo it is about
(direction's `dag/`).** socrates is the language and the gate in front of it;
artifact-dag is the format, the lint and the graph; decision-space is the
viewer. socrates' own `.socrates/` store is not used for Mark's record.

**D2. What the operator writes is ratified as written; anything else is
proposed.** An authored file under an operator scheme (`journal/1`,
`rulings/1`) is written with `ratified: <operator>, <date>`. A file under an
agent scheme (`proposals/1`) is written without it, and waits for a ruling
(D8).

**D3. The loadout grows relations: `against`, `supports`, `refines`,
`replaces`, beside the plain dependency.** Each maps to the artifact-dag edge
of the same meaning, so a challenge is part of the graph and the tension in
the record (challenges whose two ends both still hold) can be counted.

**D4. A scheme is a fixed, versioned list of questions with stable ids.**
Files are never rewritten into a new version; numbers compare by question
id. Schemes are data (`schemes/*.json`), compiled into the binary.

**D5. The gate checks form; meaning is proposed.** Missing done states,
dangling references and decisions resting on nothing are gate errors. A
conflict between two decisions is a judgment: a reader writes it as a
statement with an `against` link, in a `proposals/1` file.

**D6.** *Replaced by D8.* (A proposal was adopted only by the author writing
it into an entry.)

**D7. Narrow terms grow through use; the gate warns only on them.**
*Ratified by the operator, 2026-12-03; restated in terms by D12.* A def
that `refines` another is narrow; one that refines nothing is broad. A
decision using a narrow term that links to none of the decisions already in
force using it (by a dependency, `replaces`, `refines` or `against`) gets the
warning `W_UNLINKED`. Broad terms (`stratta`) carry too many decisions for
the warning to mean anything; a check for them was tried in the pilot and
dropped (58 hits in a week). New narrow terms are defined where they are
first needed:

```
## observed — What did I find to be true?

[def_1](refines def:stratta) *stratta verification* : checking that a change to stratta does what its spec says

## decided — What do I decide?

[act_1](attest_2) *stratta verification* goes first, then Mjolnir
  done: one change has gone through every link of the chain
```

A later decision using *stratta verification* that links to none of the
ones in force gets:

```
W_UNLINKED act_1: 1 decision(s) in force using *stratta verification*, none linked
  (replaces, refines, against, or a dependency): claim:2026-12-03-morning-act-1 (warning)
```

A warning does not refuse the file.

**D8. A proposal is ratified in one of two ways: accepted as written, or
revised, when the operator's own version replaces it.** *Ratified by the
operator, 2026-12-03.* A version the operator writes in the notation is
accepted by being written. One an agent renders from the operator's words is
a proposal, accepted like any other. Pasting a proposal's words back
verbatim is an acceptance; insisting on restatement would be a later
decision. In practice:

- the viewer offers **Accept**, **Reject** and a **Revise** box holding the
  proposal in the notation, `replaces` already filled in;
- its "Copy rulings" output goes to `socrates rule <file>`, which writes
  `ratified:` or `rejected:` into the node and each revision into a
  `rulings/1` file; that file is committed and exported like any authored
  file, and its `replaces` link closes the proposal;
- `socrates accept <id>…` and `socrates reject <id>…` do the same from the
  command line, for rulings given in chat.

**D9. The full move: socrates writes the nodes.** *The operator's choice,
2026-12-03: "move directly to what the ideal eventual system would be."*
`socrates export` writes artifact-dag nodes straight into the record's
`dag/`. direction's `bin/journal.py` (the pilot gate) and `bin/claims.py`
(the agent's claim writer) are retired; there is one gate, here.

**D10. An authored file is frozen once its nodes are written.** *Ratified by
the operator, 2026-12-03.* Export needs the file committed and stamps each
node with the commit. A file whose statements differ from its nodes is
refused (`E_FROZEN`); a correction is a new file with `replaces`.

**D11. Any number of authored files, under any scheme, anywhere the record
names.** A record is configured by `socrates.json` at its root:

```json
{"name": "direction", "operator": "mark", "dag": "dag",
 "authored": ["2026"], "rulings": "{yyyy}/{mm}/{date}/rulings"}
```

Ids are file-based (`claim:<file stem>-<type>-<n>`), so several entries in
a day, under the same questions or not, never collide. Files of one day are
ordered by the commit that first added them (an uncommitted file comes
last), and each file must account for every decision still open in the
files before it (`carry`).

**D12. A def stays definitional; what a statement is about is the terms it
uses.** *Ratified by the operator, 2026-12-04.* A def fixes what a term
means, a glossary entry or axiom other statements rest on, as in loadout v0.
It is not a tag or a subject label. The December 3 spec had also made a def
the subject of a statement (`on: <def>`), carried over from direction's
claims layer, where artifact-dag's definition nodes served as subjects; that
led agents to write defs as labels (`emotional-stability`, `analysis-ban`).
`on:` is removed. The term rule is checked in authored files: each `*term*`
in a body must have a def (`E_TERM_UNDEF`), a decision must use at least one
(`E_NO_TERM`), and export writes each term as a `uses` edge. Nodes carry no
`subject` field.

## Steps

1. ~~Pilot in direction~~ — superseded by D9 before it ran a week.
2. ~~Review the pilot~~ — replaced by the operator's test of the port.
3. **Port the gate here.** Done 2026-12-04: `check`, `export`, `new`,
   `related`, `metrics`, `accept`, `reject`, `rule`
   (`lib/socrates/record*.ex`, `authored.ex`, `scheme.ex`; tests in
   `test/authored_test.exs`).
4. **direction on socrates.** A clean slate: the agent-read claims are
   removed from `dag/`, the definitions are kept after the operator reviews
   the list, `socrates.json` is added, and the journal starts from its first
   structured entry. Old entries can be rendered into the scheme as
   proposals if ever wanted.
5. **Threads.** The archive pass writes an agent's reading of a thread as a
   `proposals/1` file; the operator's decisions in a thread are rulings or
   his own authored file (agent-files' `archive-thread` and `log-decision`).
6. **Intake on prose.** Loadout v0's `intake` decomposes a journal entry's
   notes into a `proposals/1` file.

## Not decided

- Whether a closed decision (done, dropped) gets a node in the record, so
  the viewer can show it closed. Today it lives in the authored files' carry
  answers and in `metrics`.
- Whether `W_UNLINKED` should also read decisions in committed files not yet
  exported (it reads the `dag/` only).
