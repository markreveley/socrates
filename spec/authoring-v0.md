---
title: "Authoring v0 — writing statements directly"
status: normative for the pilot (plan 0007); the reference gate is direction's bin/journal.py until the gate is ported here (plan 0007, step 3)
date: 2026-12-03
---

# Authoring v0

The text form an author writes by hand: the same bracket notation `render`
prints, read back as input. Writing it is decomposing your own prose
yourself, so what you write is ratified as written (plan 0007, D2). A model's
decomposition of prose is the same notation, and lands `proposed`.

This spec covers one file holding one author's statements under a
**scheme**: a fixed, versioned list of questions (D4). The first scheme is
direction's daily journal, `journal/1`.

## A file

```
scheme: journal/1

## observed — What did I find to be true?

[attest_4] Gray Swan acknowledged my rejected break was a bug
  on: security
[attest_5] as I present now, I was not admitted to the Mox safety event

## challenged — What pushes against something I hold?

[ref_1] a source on what safety roles ask of applicants
  at: https://…
[attest_7](ref_1, against infer_2) certain aspects of safety require strong technical backgrounds

## concluded — What do I conclude?

[infer_1](attest_4) security judges results
[infer_2](attest_5) safety admission judges presentation
[infer_3](infer_1, infer_2) security and safety judge opposing signals
```

- The first line names the scheme. A file without one is not an authored
  file and nothing here applies to it.
- `## <question id> — <question>` opens a section. The question id is the
  first word; the scheme says which ids exist, in what order, and which
  statement types each takes. Every question is answered, in order: `none`
  where nothing applies.
- A statement is one line: `[<type>_<n>](<references>) <body>`. The
  references and their parentheses are optional. A body is one line.
- Field lines follow their statement, indented two spaces or more:
  `<key>: <value>`.
- `<!-- … -->` is a comment and is ignored, on its own line or after one.
- Text that is neither a statement, a field nor a section is refused
  outside sections the scheme marks as prose.

## Types

The six of loadout v0, unchanged: `def`, `ref`, `attest`, `infer`, `act`,
`did`. A def is written `[def_<n>] *term* : what it means`.

## References and relations

Inside the parentheses, comma-separated. Each is an id, optionally preceded
by a relation:

| written | means | artifact-dag edge |
|---|---|---|
| `attest_2` | rests on it (loadout v0's dependency) | `depends_on` |
| `against infer_2` | is evidence against it | `contradicts` |
| `supports act_1` | is evidence for it, given after it | `supports` |
| `refines act_1` | is a narrower version of it | `refines` |
| `replaces claim:…` | replaces it; it no longer holds | `supersedes` |
| `def:<slug>` | uses the term | `uses` |

An id is local (`attest_2`, in this file), a claim in the record
(`claim:<slug>`, including one written from an earlier authored file:
`claim:<date>-<type>-<n>`), or a definition (`def:<slug>`).

The relations are a loadout growth (plan 0007, D3). They exist so that a
challenge is part of the graph and not a note: `against` is how one
statement pushes on another, and the count of `against` links whose two
ends both still hold is the **tension** the record carries.

## Fields

| field | on | means |
|---|---|---|
| `on` | any but def; required on `act` | the subject: a `def:` slug |
| `done` | `act`, required | what is true when it is done |
| `by` | `act` | the date it is due, `YYYY-MM-DD` |
| `to` | `act` | who will see the result |
| `evidence` | `did` | a link to what shows it was done |
| `at` | `ref`, required | where it points: a URL or a path |
| `kind` | `attest` | a label: fact (default), belief, feeling, want |
| `title` | any | a short title for viewers; the body is used when absent |

## The gate

Run on every authored file; a file with any error is refused whole, and
nothing is written from it. Codes shared with loadout v0's gate keep their
names.

| code | refuses |
|---|---|
| `E_SCHEME` | no scheme line, or a scheme the gate does not know |
| `E_DATE` | a file name that does not start with the file's date |
| `E_SECTION` | an unknown, missing, repeated or out-of-order section |
| `E_EMPTY` | an empty section without `none`, or a statement with no body |
| `E_STRAY` | prose outside a prose section |
| `E_TYPE`, `E_ID_FORM`, `E_DUP_ID` | an unknown type, an id not `<type>_<n>`, an id used twice; a def whose term is already defined |
| `E_TYPE_SECTION` | a type the question does not take |
| `E_FIELD` | a field the type does not have, given twice, or malformed |
| `E_REL` | a reference that is neither an id nor a relation and an id |
| `E_DANGLING_DEP` | a reference that resolves to nothing |
| `E_DEP_ORDER` | resting on a statement written after it (a later reason `supports` instead) |
| `E_CYCLE` | a loop through rests-on, supports, refines or replaces |
| `E_ACT_NO_DEPS` | an `act` that rests on nothing: the is/ought bridge of canon's practical syllogism, enforced |
| `E_INFER_NO_DEPS` | an `infer` drawn from nothing |
| `E_NO_DONE` | an `act` without a done state (`?`, `???` and `tbd` are not one) |
| `E_NO_SUBJECT`, `E_UNKNOWN_SUBJECT` | an `act` with no `on`, or an `on` that is not a definition |
| `E_REF_NO_ORIGIN` | a `ref` with no `at` |
| `E_NO_AGAINST` | a statement under a challenge question that pushes against nothing |
| `E_DIRECTION`, `E_CARRY` | scheme-specific answers in the wrong form (see the scheme) |

The gate checks form. Whether two decisions conflict in meaning is not form:
that is a judgment, so a reader (an agent) proposes it as a statement with an
`against` link, and the author adopts it by writing it (plan 0007, D6).

## Writing into the record

Each statement of a file the gate passes becomes one node in artifact-dag's
format (its SCHEMA, "Statements"):

| node field | from |
|---|---|
| `id` | `claim:<date>-<type>-<n>`; a def is `def:<slug of term>` |
| `subtype` | the type |
| `kind` | `act` decision, `did` fact, `infer` belief, `ref` fact, `attest` its `kind` field |
| `subject` | `on` |
| edges | the references, by the table above |
| `said_by`, `made` | the author, the file's date |
| `ratified` | `<author>, <the file's date>` (D2) |
| body | the statement's body, verbatim |

Fields not in the node (`done`, `by`, `to`, `evidence`, `at`) stay in the
file, which is the source and wins (direction POLICY P28).

## Not in v0

- The term rule (`*x*` as a term use) is not checked in authored files.
- Bodies are one line.
- A scheme's prose section is not decomposed by the gate; a model may
  propose statements from it, which land `proposed`.

## Schemes

A scheme fixes its question ids, their order, the types each takes and any
answer forms of its own. Its version is in the scheme line. Question ids are
never renamed or reused for a different question; a new version adds or
retires questions. Files are never rewritten into a newer scheme. Numbers
compare across versions by question id, so a change shows as a mismatch only
on the questions that changed (D4).

`journal/1` is defined in direction's
`md/plans/2026-12-03-structured-journal/structured-journal.md`.
