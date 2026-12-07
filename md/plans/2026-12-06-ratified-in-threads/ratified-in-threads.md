# Plan: a record built only from ratifications in threads

> Status: accepted · 2026-12-06

socrates is rebuilt around one rule: a statement exists because the operator ratified its exact words in a thread, and a script, not an agent, turned that line into the statement's file. It supersedes the record commands of [plan 0007](../../../plans/0007-authoring-and-the-dag.md) and sets [plan 0008](../../../plans/0008-types-and-records.md) aside.

The operator agreed to D1 to D9 in the thread that wrote this plan, as a design to build. None of it is ratified: how a thing is ratified is what the plan builds. D1 to D9 become statements in the record in step 3; until then they are kept here.

## Why this exists

- A work review of the record commands, kept in the archive repo, ran and read this repo at `0c6c59e`. It found that the record could say what the operator had not said:
  - an agent's proposal displaced a ratified decision before any ruling, and still after a rejection;
  - an agent's sentences were recorded as the operator's, and decisions the operator had ratified in one wording were filed again, as proposals, in another;
  - a definition an agent wrote blocked the operator's own;
  - "ratified" meant one thing in the plans and another in the record.
- The operator, reading the fixes proposed for those findings, could no longer follow the rules being stacked on one another. He proposed starting again from a base he can trace: ratify the most basic statements first, and let nothing rest on a statement that is not ratified.
- The fixes would have added commands and states. This design removes the states the findings came from.

## The design

- **D1. One way in.** A statement enters the record only when the operator ratifies it in a thread. Nothing is entered by writing or editing a file, so every statement has one kind of source: a turn in a transcript.
- **D2. One form.** The operator ratifies with a line in a fixed form, which a script reads without judgment:
  - `"<exact words>" ratify`, for words of the operator's own;
  - `ratify <label>`, for a sentence an agent showed under that label earlier in the thread. A label is unique within a thread, and a labelled sentence sits on a line of its own, in a fixed form.
  - `REJECT <label>`, with the operator's own phrasing after it if he has one, refuses a labelled sentence. An agent answers with that phrasing exactly, or with a restatement that quotes it, under a new label.
- **D3. A script creates the statements.** It reads a transcript and writes one file per ratified sentence: the exact words, a link to the transcript and turn they came from (its source), who worded them (the operator, or the agent that showed them), and what the line says they rest on. Run twice on one transcript, it writes the same files. No agent chooses, rewords or dates anything. A statement is what the script creates from one such line.
- **D4. The record holds ratified statements only.** A sentence shown under a label and neither ratified nor rejected by the end of its thread is not in the record. The script files each such sentence as a proposal, one file in a dated folder of proposals, linking to the line of the transcript that showed it, so it is kept and nothing can be built on it.
- **D5. Statements are built only on the record.** A statement may rest only on statements in the record, and a term it marks (`*term*`) must have a definition in the record. An agent marks each term in a sentence it proposes. The script refuses a marked term with no definition. A script cannot tell which other words are terms, so whether an unmarked word needed a definition stays the operator's judgment when he reads the sentence.
- **D6. A ratified statement never changes.** To change one, the operator ratifies a new statement that says it supersedes the old. Only a statement in the record supersedes anything. When a statement is superseded, nothing else changes by itself: the script lists every statement that rests on the superseded one, or that marks the term it defined. Each stays as it is, and nothing new may rest on it until the operator has ratified it again in the context of the superseding statement, or superseded it too. The cost is accepted: superseding a base definition means ratifying again what stands on it.
- **D7. socrates checks only what a script can check:** that the words are in the transcript at the turn named, that what a statement rests on is in the record, that each marked term is defined, and that nothing in the record has changed.
- **D8. Every further rule is a ratified statement.** What a decision needs, which types exist, how a rejection is answered: each is added later, one at a time, as a statement the operator ratified, and each check in the program names the statement it enforces. The program's own rules are the first statements in its record.
- **D9. The viewer shows the record and takes no rulings.**

### The seed

One part cannot be ratified through itself, because it has to exist first: the ratify line (D2) and the script that reads it (D3). The operator accepts that seed by accepting this plan. Everything else is ratified on top of it, starting with definitions of the seed's own words.

### What a statement has

- An id that never changes and is never reused. A definition's id is not its term, so a term can be defined again by a statement that supersedes the old definition.
- A type. Two to begin with: a definition, which says what a term means, and a rule, which says what MUST, MUST NOT or MAY happen. Those three words, in capitals, are read as RFC 2119 reads them. SHOULD is left out: a rule that may be broken for a good reason cannot be checked. The six types of loadout v0 come back when they are first needed, each through ratified definitions.
- Its words, exactly as ratified.
- What it rests on, and the terms it marks.
- Its source: a link to the transcript of the thread it was ratified in, landing on the turn that holds the ratify line, pinned to the commit of the record's repo that holds that transcript. Anyone reading a statement can open the exact words in the thread they came from. Its date is the turn's.
- Who worded it.

### Conditions

- A transcript is the saved file of a whole thread: every turn of the operator's and every reply of the agent's, word for word. A statement's words are copied from it. The script reads only a transcript that a script made from the log the session itself wrote. That export script exists already, and every thread archived from such a session goes through it. A transcript an agent wrote from the conversation is not read: an agent's recounting can drop, reorder or reword a turn, and nothing can check it against an original. So a medium with no such log, regular chat among them, is ruled out as a place to ratify until it has one. A thread held there can still be archived to be read.
- The operator often dictates his turns. The form of the ratify line has to survive dictation: a label can be said aloud, and the spec says exactly how the script reads capitals and punctuation.
- The order of statements comes from the transcripts, not from git history, so a shallow clone gives the same result.
- Each check ships with a test that was shown failing first, and the tests run the command from the command line, as a person would.

## What it removes

- Proposals files, and the pass that reads a thread afterwards for decisions.
- `accept`, `reject` and `rule`, and rulings made in the viewer.
- The states "proposed" and "rejected" in the record, and with them the questions of what is frozen and what is in force.
- Statements entered from a file the operator writes. The structured journal entry (`journal/1`), `new`, the carry question and `metrics` are set aside until they are rebuilt on this base. What a journal entry raises is ratified, if at all, in the discussion after it, which is a thread.

The store commands of plan 0001 are not touched.

## Steps

1. **(agent)** Write the exact form of the ratify line and of a labelled sentence as a short spec, and show it to the operator before building on it.
2. **(agent)** Build the script of D3, D4 and D7 against that spec.
3. **(operator, with an agent)** Ratify the first statements in a thread: definitions of operator, agent, thread, turn, transcript, statement, ratify, record, definition, term, rule and supersede; then D1 to D9 as rules; then how a REJECT is answered.
4. **(agent)** In the record's repo, once the operator says so: take out the statements and definitions the earlier commands wrote, and bring its governing documents, and the skills that archive a thread, in line with D1 to D4.
5. **(operator)** Decide what becomes of plans 0007 and 0008: the journal scheme, a record for each repo, and which program owns the node types.
