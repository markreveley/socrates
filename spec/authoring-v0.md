---
title: "Authoring v0 — writing statements directly"
status: normative (plan 0007); the gate is `socrates check`, `export` and the rulings commands (lib/socrates/record*.ex)
date: 2026-12-03, revised 2026-12-04
---

# Authoring v0

The text form an author writes by hand: the same bracket notation `render`
prints, read back as input. Writing it is decomposing your own prose
yourself, so what you write is ratified as written (plan 0007, D2). A model's
decomposition of prose is the same notation, under an agent scheme, and
lands `proposed` until the operator rules on it (D8).

This spec covers files of statements under a **scheme**: a fixed, versioned
list of questions (D4), and the **record** they are written into: a
repository with a `socrates.json` and an artifact-dag folder.

## A file

```
scheme: journal/1

## observed — What did I find to be true?

[attest_4] Gray Swan acknowledged my rejected break was a bug in its *red teaming* event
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

A def is a definitional statement: it fixes what a term means, and other
statements rest on it. It is not a tag or a category (plan 0007, D12).

## Terms

Loadout v0's term rule holds in authored files. In a body, `*…*` is
reserved for terms: each span is a use of a term, and emphasis is written
without asterisks. A term resolves to the def whose term has the same slug
(`*Stratta verification*` and `*stratta verification*` both resolve to
`def:stratta-verification`), defined in the same file or anywhere in the
record. A def's own term, before the colon, is not a use; terms in its
meaning are.

What a statement is about is the terms it uses. There is no subject field:
a decision on stratta verification says so in its words,
`[act_1](attest_2) *stratta verification* goes first`. A decision must use
at least one term. Export writes each term used as a `uses` edge to its def,
and `related`, `metrics` and the narrow-term warning read those edges.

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
(`claim:<slug>`, including a statement of an earlier authored file:
`claim:<file stem>-<type>-<n>`), or a definition (`def:<slug>`).

The relations are a loadout growth (plan 0007, D3). They exist so that a
challenge is part of the graph and not a note: `against` is how one
statement pushes on another, and the count of `against` links whose two
ends both still hold is the **tension** the record carries.

## Fields

| field | on | means |
|---|---|---|
| `done` | `act`, required | what is true when it is done |
| `by` | `act` | the date it is due, `YYYY-MM-DD` |
| `to` | `act` | who will see the result |
| `evidence` | `did` | a link to what shows it was done |
| `at` | `ref`, required | where it points: a URL or a path |
| `kind` | `attest` | a label: fact (default), belief, feeling, want |
| `title` | any | a short title for viewers; the body is used when absent |
| `said_by`, `source` | any, agent schemes only | who said it, and where |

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
| `E_TERM_UNDEF` | a `*term*` with no def in the file or the record (loadout v0's code) |
| `E_NO_TERM` | an `act` that uses no term, so says nothing of what it is about |
| `E_REF_NO_ORIGIN` | a `ref` with no `at` |
| `E_NO_AGAINST` | a statement under a challenge question that pushes against nothing |
| `E_DEF_FORM` | a def not written `*term* : what it means` |
| `E_NO_REPLACES` | a statement under a revision question (`rulings/1`) that replaces nothing |
| `E_DIRECTION`, `E_CARRY` | scheme-specific answers in the wrong form; for carry, a decision open in an earlier file and not accounted for |
| `E_FROZEN` | a file whose nodes are written and whose statements now differ from them (D10) |

One warning, which does not refuse the file:

| code | warns |
|---|---|
| `W_UNLINKED` | a decision using a narrow term (a def that `refines` another) that links to none of the decisions in force using it (D7) |

The gate checks form. Whether two decisions conflict in meaning is not form:
that is a judgment, so a reader (an agent) proposes it as a statement with an
`against` link, and the author adopts it by writing it (plan 0007, D6).

## Writing into the record

Each statement of a file the gate passes becomes one node in artifact-dag's
format (its SCHEMA, "Statements"):

| node field | from |
|---|---|
| `id` | `claim:<file stem>-<type>-<n>`; a def is `def:<slug of term>` |
| `subtype` | the type |
| `kind` | `act` decision, `did` fact, `infer` belief, `ref` fact, `attest` its `kind` field |
| edges | the references, by the table above, and a `uses` edge to the def of each term the body uses |
| `done`, `by`, `to`, `at`, `evidence` | the fields of the same name |
| `said_by`, `made` | the operator (or an agent scheme's `said_by`), the file's date |
| `document`, `section`, `order` | the file, the question, the line |
| `sources` | `<record> at <commit>, line <n>` |
| `ratified` | operator schemes: `<operator>, <the file's date>` (D2); agent schemes: none, until a ruling |
| `rejected` | written by a ruling only: `<operator>, <date>` |
| body | the statement's body, verbatim |

Definitions go to `<dag>/definitions/<slug>.md`, claims to
`<dag>/claims/<date>/<file stem>-<type>-<n>.md`. The file is the source and
wins; it is frozen once written (D10).

## The record

A repository with `socrates.json` at its root:

| key | means | default |
|---|---|---|
| `name` | the prefix of each node's `document` and source | the folder's name |
| `operator` | who an operator scheme's statements are ratified by | `operator` |
| `dag` | the artifact-dag folder | `dag` |
| `authored` | folders searched for authored files | `["."]` |
| `rulings` | where `rule` writes revisions; `{yyyy}`, `{mm}`, `{date}` are filled in | `rulings` |

An authored file is any `.md` under `authored` whose first line is a scheme
line, outside the `dag` folder and dot-folders. Its name starts with its
date. Files are ordered by date, then by the commit that first added them;
uncommitted files come last. A reference to an earlier file's statement, and
the carry a file owes, follow that order.

Export needs the file committed and passing the gate; it writes every node,
then lists them. Exporting a file already written does nothing. `export`
with no files exports every committed authored file not yet written.

## Rulings (D8)

A proposed node is accepted (`ratified:` is written into it), rejected
(`rejected:`), or revised. A revision is the operator's statement in the
notation, with `replaces <the proposal's id>`; `socrates rule` renumbers the
revisions it is given and writes them into one `rulings/1` file, refused
whole if any revision fails the gate. That file is committed and exported
like any other, so the revision is ratified and supersedes the proposal.

`socrates rule <file>` reads the viewer's output:

```json
{"rulings": {
  "claim:2026-12-04-thread-act-1": {"ruling": "revised", "at": "2026-12-04T10:02:00Z",
    "revision": "[act_1](claim:2026-12-04-thread-infer-1, replaces claim:2026-12-04-thread-act-1) agree the done states for *stratta* first\n  done: they are in stratta's next.md"},
  "claim:2026-12-04-thread-infer-1": {"ruling": "accepted", "at": "2026-12-04T10:00:00Z"}
}}
```

## Not in v0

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

The schemes are in [`schemes/`](../schemes/):

| scheme | author | questions |
|---|---|---|
| `journal/1` | operator | did, observed, challenged, concluded, decided, direction, carry, notes |
| `proposals/1` | agent | proposed, notes |
| `rulings/1` | operator | revised |

A scheme section may set `types` (what it takes), `require_against`,
`require_replaces`, `may_be_empty`, and `answer`: `statements` (default),
`direction` (`act_<n>: <line of work>`), `carry`
(`claim:<id> done|dropped|open (<ids>)`) or `prose`.
