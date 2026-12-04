---
title: "Plan 0008 — definitions and subjects in the record, and an order among terms"
status: proposed 2026-12-04 — D1 is the operator's proposal; the choice of (a) or (b) under it and D2 wait on his ruling
date: 2026-12-04
---

# Plan 0008 — definitions and subjects in the record, and an order among terms

Plan 0007's D12 settled what a def is in the language: a definitional
statement, `[def_1] *term* : what it means`. A statement is about the terms it
uses. The language is fixed, but the store is not. `socrates export` writes
a def as an artifact-dag `definition` node, and in artifact-dag that node
type does two jobs.

## What is true today

- **A term and its meaning.** artifact-dag matches a definition's title in
  other nodes' text (`src/facts.js`, `termForms`), finds a narrower
  definition by its title, and builds glossaries from definitions
  (`bin/dag-to-glossary.js`). This is the definitional job, the same one as
  a socrates def.
- **Something filed under.** A resource is "filed under the definitions it
  is about" through `topics` (artifact-dag's README; lint rule
  `topic_not_definition`). The bookmarks repo's `topics/` are 50
  `definition` nodes used this way. direction's claims layer (November 30)
  used definitions as each claim's `subject:`, and agents wrote 34 of them
  as labels (`analysis-ban`, `emotional-stability`). This is a subject's
  job.
- socrates joined its def to that node type on 2026-12-03 by the shared
  name, and plan 0007 D7 was ratified in the words "a narrow subject is a
  def that refines another def". D12 fixed the language, but defs are still
  written into `dag/definitions/` beside the 34 labels.

## Decisions

**D1. Something a node is filed under is a subject, not a definition.**
*The operator's proposal, 2026-12-04: "rename DAG definitions to
something like subject or topic, but subject would be my preferred. I
don't see how it can remain definitions after what happened here."* One
word, one meaning in every repo that uses artifact-dag. Two ways to do it:

- **(a) Split the type.** artifact-dag gains a `subject` node type for
  what claims and resources are filed under (`topics` points at subjects).
  `definition` keeps only the definitional job (term matching, glossaries),
  which is what a socrates def is, so export keeps writing defs as
  definitions. direction's 34 labels and the bookmarks repo's topics become
  subjects. direction's `dag/definitions/` then holds only definitional
  statements, and `dag/subjects/` holds the labels until direction's
  definitions plan decides whether to keep them.
- **(b) Rename the type.** artifact-dag's `definition` becomes `subject`
  everywhere, glossaries included. A socrates def is exported like every
  other statement, as a `claim` node with `subtype: def`, so the word
  "definition" leaves the store. The glossary builder would then read
  subjects, and a def would need a slug alias (`def:<slug>`) to stay
  easy to reference across files.

*Agent's recommendation: (a).* artifact-dag's term matching and glossaries
are definitional work, and (b) would hand that work to the subject type,
moving the overload instead of ending it. (a) ends it: a definition is a
term and its meaning, in socrates and in artifact-dag alike, and a subject
is what things are filed under.

**D2. Is there an order among terms, and is it enforced?** *Moved here
from direction's definitions plan, Q2, by the operator, 2026-12-04.*
`refines` already gives an order: *stratta verification* refines *stratta*.
Options: leave it to use (a narrow term refines a broad one where it
matters, as D7 needs); or fix a set of root terms and have the gate refuse
a def that does not refine its way up to one.

*Agent's recommendation:* leave it to use for now, and look again after a
week of entries, from what got defined. If roots are wanted, they are
named by the record (`socrates.json`), not by socrates, since each record
has its own lines of work.

## Steps

1. **(operator)** Rule on D1, choosing (a) or (b), and on D2.
2. **(agent)** Write what was decided: in artifact-dag first (its own plan
   and `next.md`, since the node types are its own), then socrates' export,
   spec and tests, then the records that use the type: direction's `dag/`
   (with its SCHEMA §9), decision-space's viewer and the bookmarks repo's
   topics.
