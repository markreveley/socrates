---
title: "Ratify v0: the ratify line and the labelled sentence"
status: normative; approved by the operator on 2026-12-07, with the agent's recommendation on each of the five questions (plan ratified-in-threads, step 1). The script is `socrates ratified` (lib/socrates/ratified.ex).
date: 2026-12-06, approved 2026-12-07, extended 2026-12-08
---

# Ratify v0

The exact form of the two lines the script of [the plan](../md/plans/2026-12-06-ratified-in-threads/ratified-in-threads.md) reads (D2, D3): the **labelled sentence** an agent shows, and the **ratify line** the operator writes, and what the script does with them. Everything here is the seed: it cannot be ratified through itself.

The script reads these forms without judgment. Where this spec says a line "matches", it means the whole line, after spaces at its ends are trimmed, and nothing else.

## 1. What the script reads

- **A transcript**: a file written by agent-files' export script, `thread-from-export.mjs`, from the session's own log (the plan's Conditions). The script reads no other kind.
- **The checksum.** The export script writes a line `- turns: sha256:<hex>` in the transcript's header: the SHA-256 of everything from the first turn heading to the end of the file, as written. The script refuses a transcript with no such line, or whose turns no longer match it. So a transcript an agent typed, or edited after it was written, is not read. Names are taken out only through the export script's map, before the checksum.
- **Turns.** A line `## User (HH:MM)` or `## User (YYYY-MM-DD HH:MM)` starts an operator turn; a line `## Claude` starts an agent turn. The export script dates the first operator turn and every operator turn on a new day (Pacific time), so each turn has a date. Turns are numbered from 1 in the order they appear, both kinds counted.
- **Escaped lines.** Inside a turn, the export script writes a backslash before any line that would read as a turn heading (`\## User (09:26)`), so a reply that quotes one does not split the turn.
- **Not read:** anything before the first turn (the title and the header), every line inside a fenced code block (opened and closed by a line starting with three backticks or three tildes; a turn heading closes any block left open), and, in an operator turn, every line between `<!-- pasted -->` and `<!-- /pasted -->`, the marks the export script puts round text the operator pasted. An example of a form, shown in a fence, is never taken for the real thing, and a ratify line in a pasted document is not the operator's.
- **Where each form counts:** a labelled sentence only in an agent turn; a ratify line only in an operator turn. A labelled sentence that the operator copies into his own turn is not a labelled sentence, and a ratify line in an agent's reply is not a ratification.

## 2. The labelled sentence (an agent's turn)

One line, in one of these forms:

```
[<label>] rule: <words>
[<label>] definition of *<term>*: <words>
[<label>] rule, rests on <id>, <id>: <words>
[<label>] definition of *<term>*, rests on <id>: <words>
[<label>] rule, rests on <id>, found in <transcript>#L<line>, reshows <proposal id>: <words>
```

Examples:

```
[1] definition of *ratify*: To *ratify* a sentence is to write a ratify line that names it, in a thread.
[2] rule, rests on #1: A *statement* MUST NOT change once it is ratified.
```

- **Label:** a whole number written in digits, from 1, unique within the thread. A label is something the operator says aloud, so it is only a number. Two labelled sentences in one thread with the same label are both refused.
- **The header** is everything before the first `: ` (a colon and a space). Nothing in the header holds a colon, so the first `: ` is always the end of the header. The words may hold colons.
- **Type:** `rule`, or `definition of *<term>*`, the term being the one the sentence defines.
- **Clauses:** after the type, any of `rests on`, `found in` and `reshows`, each at most once, in any order, each followed by its items separated by `, `. A header with any other clause, or an item holding a space, is not a labelled sentence.
- **Rests on:** ids of statements. `#<label>` is short for a statement ratified earlier in the same thread (section 4 gives ids).
- **Found in:** where the sentence was decided, when that is not the line that shows it; a sentence shown as it is decided has none. Each place is one of:
  - `<file>#L<line>`, for an earlier thread: `<file>` is the name, without `.md`, of a committed file in the repository, such as an earlier transcript (`2026-12-06_socrates-ratify-v0#L212`). It is how an audit points at a decision made in prose that no one labelled. The file need not be a transcript the export script wrote: the script checks only that exactly one committed file has that name, that it is unchanged since its last commit, and that it has that line.
  - `"<words>"`, for the same thread, whose line numbers do not exist while it runs: words copied from the earlier line, in straight or curly quotes, holding no colon and no `, `. Exactly one line of the thread before the turn that shows the sentence must hold them; that line is the place. It is how a sentence shown at the end of a thread points at the decision made in prose earlier in it.

  The script does not check that the place says what the sentence says.
- **Reshows:** ids of proposals open in earlier threads (section 6) that this sentence shows again, reworded or not. A proposal's id is the `id:` in its file.
- **Words:** everything after the header's `: `, copied exactly as they stand, Markdown included. They hold no `**` (bold) and no backtick; a line that does is refused.
- **Marked terms:** text between single asterisks, `*term*`. Letters right after the closing asterisk are not part of the term, so a plural is written `*statement*s` and marks `statement`. Terms are compared in lower case: `*Statement*` at the start of a sentence marks `statement`. A definition's own term needs no other definition.

## 3. The ratify line (the operator's turn)

One line, in one of these forms. Keywords are read in any case, and one `.` or `!` at the end of the line is ignored, because dictation capitalizes and punctuates.

| form | example | does |
|---|---|---|
| `"<words>" ratify rule` | `"Agents MUST NOT reword the operator." ratify rule` | ratifies the operator's own words, as a rule |
| `"<words>" ratify definition of <term>` | `“A thread is one conversation.” Ratify definition of thread.` | ratifies the operator's own words, as the definition of a term |
| `ratify <label>[, <label>]...` | `ratify 3`, `Ratify 3, 4 and 7.` | ratifies sentences an agent labelled earlier in the thread |
| `reject <label> [<phrasing>]` | `REJECT 4 a ratified statement never changes` | refuses a labelled sentence; the phrasing, if any, is what the agent answers with (D2) |
| `"<words>" propose [<type>]` | `"A *widget* waits." propose`, `"A *widget* waits." propose rule` | files the operator's own words as a proposal, not as a ratification |

- **Own words:** the line starts with a quote mark, and the last quote mark in it is followed by ` ratify`. Straight (`"`) and curly (`“ ”`) quotes are both read. The words are everything between the first and the last quote mark, copied exactly: capitals, punctuation and any quote marks inside are kept. `“Bananas are yellow.” Ratify rule.` ratifies `Bananas are yellow.`
- **The type of own words** is named after `ratify`: `rule`, or `definition of` and the term (asterisks round it, if typed, are dropped; it is compared in lower case). A line that names no type, such as `"bananas are yellow" ratify`, is refused and kept as a proposal (section 6), with the refusal in its file.
- **Propose:** `"<words>" propose`, with a type after it or none, files the words as a proposal on purpose: for a statement whose terms are not yet defined, or one to come back to. Nothing in it is checked but the type, if one is named; a type that is neither `rule` nor `definition of <term>` is refused, and the words are still filed. An agent shows a proposal back later under a label, with `reshows`.
- **Own words rest on nothing** they do not mark: the line has no place for a rests-on list. Terms the operator types between asterisks are marked, and are checked as in section 2.
- **Labels in a line:** separated by commas, spaces or `and`. Digits, or the words `one` to `twenty`, which dictation often spells out: `ratify three` ratifies label 3. Each label is one sentence, ruled on by itself.
- **Order:** a label must have been shown in an agent turn before the ratify line's turn. A label is ruled on once: after it is ratified or rejected, a second `ratify` or `reject` of it is refused, and the first ruling stands. A ratification the script refuses (section 5) is not a ruling, so the label stays open: ratify the definition it lacked, then ratify the label again.
- **Several labels in one line** are taken in the order written, so a sentence may rest on one ratified earlier in the same line.
- **Anything else is conversation.** A line that does not match exactly, such as `I'd ratify 3 once it's reworded`, ratifies nothing.

## 4. Ids

The script gives each statement an id taken from where it came from, so running it twice gives the same ids and no id is reused:

- a labelled sentence: `<transcript>#<label>`, as `2026-12-07_first-definitions#3`;
- the operator's own words: `<transcript>#t<turn>`, as `2026-12-07_first-definitions#t12`, and `#t12-2` for a second own-words line in the same turn.

`<transcript>` is the transcript's file name without `.md`. A transcript that holds a ratification is never renamed. A statement from an earlier thread is cited by its id; one from the same thread by `#<label>`.

## 5. What the script refuses

Each refusal is of one line, says why, and stops nothing else: the other lines of the transcript are still read. The script prints every refused line with the reason, for the transcripts named on its command line (for all of them, when none is named), so a run reports its own thread's refusals and not an earlier thread's again. A refused sentence, an agent's or the operator's own words, stays a proposal (section 6), with the reason in its file.

A ratification is refused when:

1. its label was never shown earlier in the thread, or was shown twice;
2. its label was already ratified or rejected;
3. it rests on an id that is not in the record (D5, D7);
4. it marks a term with no definition in the record (D5, D7);
5. it is a definition of a term the record already defines (D6: the form of supersession is ratified later, as a rule, so v0 refuses this case);
6. it is an own-words line that names no type, or a labelled sentence whose words hold `**` or a backtick;
7. a place it was `found in` is not exactly one committed, unchanged file of that name, or that file has no such line; or quoted words that no line, or more than one line, of the thread before the sentence's turn holds;
8. it `reshows` an id that is not a proposal left open in an earlier thread.

## 6. What the script writes

`socrates ratified --record <dir> --proposed <dir> <transcript>...`, run in the git repository that holds the record and the transcripts.

- **A statement file** for each ratification, at `<dir>/<transcript>/<label>.md` (or `t<turn>.md`), written once and never rewritten:

  ```
  ---
  id: 2026-12-07_first-definitions#2
  type: rule
  rests_on: [2026-12-07_first-definitions#1]
  terms: [statement]
  worded_by: agent
  date: 2026-12-07
  transcript: 2026/12/2026-12-07/outputs/first-definitions/2026-12-07_first-definitions.md
  line: 140
  shown: 96
  source: https://github.com/<owner>/<repo>/blob/<commit>/<transcript>?plain=1#L140
  ---

  A *statement* MUST NOT change once it is ratified.
  ```

  A sentence with `found in` adds `found_in: [<link>, ...]` after `source`, each a link to the line, pinned to the last commit that changed that file; one with `reshows` adds `reshows: [<proposal id>, ...]`.

  A definition has `term:` after `type: definition`. `worded_by` is `operator` or `agent`. `line` is the ratify line, `shown` the labelled sentence's line (agent-worded only). `source` links to the ratify line, pinned to the last commit that changed the transcript; the transcript must be committed and unchanged when the script runs. The date is the turn's (D3, "What a statement has").
- **A proposal file** for each sentence shown and neither ratified nor rejected, for each own-words line filed with `propose`, and for each own-words line the script refused, at `<proposed>/<date>/<transcript>-<label>.md` (or `-t<turn>.md`), the date being the day of the turn that showed it. It is in the statement file's form, with `type: none` for own words that named no type, `line` and `source` pointing at the line that showed it, and the reasons any ratification of it was refused:

  ```
  refused:
    - "line 142: marks *thread*, which has no definition in the record"
  ```

  It carries `found_in:` and `reshows:` as the statement file does; a place that could not be checked is given as written.

  The script rewrites its proposal files on each run, and removes one, saying why, when:
  - a later turn of the same thread ratified or rejected it;
  - a sentence in a later thread `reshows` it, whatever is then done with that sentence: the newer showing takes its place, and if it is left open in turn, it is the proposal, carrying `reshows:`;
  - a statement in the record has exactly its words, and the same type (any type, for own words filed with none). Words that differ by a character are not the same to the script: whether two wordings make the same claim is a judgment, and the script makes none (D7).

  A file in the proposals' folders that names no transcript is not the script's, and is left alone. Nothing can rest on a proposal (D4); to enter the record, it is shown again in a thread under a label and ratified there. A label shown twice in a thread gives two proposals, `<label>-L<line>`.
- **Order.** Transcripts are read in the order of their first turn's date and time, then by name; each from top to bottom. Git history plays no part, so a shallow clone gives the same result.
- **Which transcripts.** Those named on the command line, those the record's statements and the script's proposals name, and those a `reshows` points at, found by name, so that what the script writes depends on the transcripts alone and not on which proposal files are there.
- **Checks (D7)**, on every run and alone with `--check`, which writes nothing: each statement in the record is derived again from its transcript, and must come out the same, word for word, apart from the commit in its link; its commit, where the clone has it, must hold the same line; and every transcript must still match its checksum. `--check` also prints the proposal files that are not up to date, without counting them as a failure: proposals are not the record. If any check fails, the script says which and writes nothing (exit 1).

## 7. Not in this spec

- How a REJECT is answered. The plan's step 3 ratifies it as a rule.
- Supersession. v0 does not read it: it refuses a second definition of a term (refusal 5), and a header with a `supersedes` clause is not a labelled sentence. The operator has set its form, to be ratified as rules and then built:
  - a labelled sentence may carry `supersedes <id>`, naming a ratified statement; when it is ratified, it takes that statement's place;
  - the superseded statement's file leaves the record's folder, which then holds only the ratified statements not superseded; the script still derives it from its transcript on every run, and the new statement's file carries `supersedes: [<id>]` and a link to its ratify line;
  - a statement that rests on the superseded one by id, or marks the term it defined, stays as it is, and every run lists it until a statement superseding it is ratified;
  - a statement that supersedes one with the same words is not refused as a repeat;
  - nothing new may rest on a superseded statement.

## The five questions, as decided

The operator approved the agent's recommendation on each, on 2026-12-07:

1. Own words name their type after `ratify`; with none, the line is refused and kept as a proposal (section 3).
2. The export script escapes heading-like lines inside turns and writes a checksum of the turns; this script reads only a transcript that matches its checksum (section 1).
3. The export script marks pasted text, and this script reads no ratify line inside it (section 1).
4. Several labels may be ratified in one line (section 3).
5. Ids are taken from the source (section 4).

On 2026-12-07 the operator also retired the `proposals.md` beside each transcript: proposals are filed in dated folders, one file each, pointing at the thread they came from (section 6).

On 2026-12-08 the operator approved four more: the `propose` form for his own words (section 3); `found in`, so a sentence found in an earlier thread points at it (section 2), and, approved the same day, quoted words for a place earlier in the same thread; `reshows`, so a proposal shown again in a later thread is replaced by the newer showing (sections 2 and 6); and taking out a proposal whose exact words are already in the record (section 6).
