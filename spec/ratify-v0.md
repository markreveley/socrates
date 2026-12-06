---
title: "Ratify v0: the ratify line and the labelled sentence"
status: draft, for the operator to approve before anything is built on it (plan ratified-in-threads, step 1)
date: 2026-12-06
---

# Ratify v0

The exact form of the two lines the script of [the plan](../md/plans/2026-12-06-ratified-in-threads/ratified-in-threads.md) reads (D2, D3): the **labelled sentence** an agent shows, and the **ratify line** the operator writes. Everything here is the seed: it cannot be ratified through itself. The open questions at the end are the operator's to answer before step 2 is built.

The script reads these forms without judgment. Where this spec says a line "matches", it means the whole line, after spaces at its ends are trimmed, and nothing else.

## 1. What the script reads

- **A transcript**: a file written by agent-files' export script, `thread-from-export.mjs`, from the session's own log (the plan's Conditions).
- **Turns.** A line `## User` or `## User (HH:MM)` starts an operator turn. A line `## Claude` starts an agent turn. Turns are numbered from 1 in the order they appear, both kinds counted.
- **Not read:** anything before the first turn (the title and the provenance lines), and every line inside a fenced code block (a block opened and closed by a line starting with three backticks or three tildes). An example of a form, shown in a fence, is never taken for the real thing.
- **Where each form counts:** a labelled sentence only in an agent turn; a ratify line only in an operator turn. A labelled sentence that the operator pastes into his own turn is not a labelled sentence, and a ratify line in an agent's reply is not a ratification.

## 2. The labelled sentence (an agent's turn)

One line, in one of these forms:

```
[<label>] rule: <words>
[<label>] definition of *<term>*: <words>
[<label>] rule, rests on <id>, <id>: <words>
[<label>] definition of *<term>*, rests on <id>: <words>
```

Examples:

```
[1] definition of *ratify*: To *ratify* a sentence is to write a ratify line that names it, in a thread.
[2] rule, rests on #1: A *statement* MUST NOT change once it is ratified.
```

- **Label:** a whole number written in digits, from 1, unique within the thread. A label is something the operator says aloud, so it is only a number. Two labelled sentences in one thread with the same label are both refused.
- **The header** is everything before the first `: ` (a colon and a space). The type and the rests-on list hold no colon, so the first `: ` is always the end of the header. The words may hold colons.
- **Type:** `rule`, or `definition of *<term>*`, the term being the one the sentence defines.
- **Rests on:** optional; ids of statements, separated by `, `. `#<label>` is short for a statement ratified earlier in the same thread (section 4 gives ids).
- **Words:** everything after the header's `: `, copied exactly as they stand, Markdown included. They hold no `**` (bold) and no backtick.
- **Marked terms:** text between single asterisks, `*term*`. Letters right after the closing asterisk are not part of the term, so a plural is written `*statement*s` and marks `statement`. Terms are compared in lower case: `*Statement*` at the start of a sentence marks `statement`. A definition's own term needs no other definition.

## 3. The ratify line (the operator's turn)

One line, in one of three forms. Keywords are read in any case, and one `.` or `!` at the end of the line is ignored, because dictation capitalizes and punctuates.

| form | example | does |
|---|---|---|
| `"<words>" ratify` | `"bananas are yellow" ratify` | ratifies the operator's own words |
| `ratify <label>[, <label>]...` | `ratify 3`, `Ratify 3, 4 and 7.` | ratifies sentences an agent labelled earlier in the thread |
| `reject <label> [<phrasing>]` | `REJECT 4 a ratified statement never changes` | refuses a labelled sentence; the phrasing, if any, is what the agent answers with (D2) |

- **Own words:** the line starts with a quote mark and ends with a quote mark followed by ` ratify`. Straight (`"`) and curly (`“ ”`) quotes are both read. The words are everything between the first and the last quote mark, copied exactly: capitals, punctuation and any quote marks inside are kept. `“Bananas are yellow.” Ratify.` ratifies `Bananas are yellow.`
- **Labels in a line:** separated by commas, spaces or `and`. Digits, or the words `one` to `twenty`, which dictation often spells out: `ratify three` ratifies label 3.
- **Order:** a label must have been shown in an agent turn before the ratify line's turn. A label is ruled on once: after it is ratified or rejected, a second `ratify` or `reject` of it is refused, and the first ruling stands. A ratification the script refuses (section 5) is not a ruling, so the label stays open: ratify the definition it lacked, then ratify the label again. To change his mind, the operator asks for the sentence again under a new label.
- **Several labels in one line** are taken in the order written, so a sentence may rest on one ratified earlier in the same line.
- **Anything else is conversation.** A line that does not match exactly, such as `I'd ratify 3 once it's reworded`, ratifies nothing.

## 4. Ids

The script gives each statement an id taken from where it came from, so running it twice gives the same ids and no id is reused:

- a labelled sentence: `<transcript>#<label>`, as `2026-12-07_first-definitions#3`;
- the operator's own words: `<transcript>#t<turn>`, as `2026-12-07_first-definitions#t12`, and `#t12-2` for a second own-words line in the same turn.

`<transcript>` is the transcript's file name without `.md`. A transcript that holds a ratification is never renamed.

## 5. What the script refuses

Each refusal is of one line, says why, and stops nothing else: the other lines of the transcript are still read. Refused lines are listed in the thread's `proposals.md` with the reason (D4), beside the labelled sentences that were neither ratified nor rejected.

A ratification is refused when:

1. its label was never shown earlier in the thread, or was shown twice;
2. its label was already ratified or rejected;
3. it rests on an id that is not in the record (D5, D7);
4. it marks a term with no definition in the record (D5, D7);
5. it is a definition of a term the record already defines, and does not say what it supersedes (D6: the form of supersession is ratified later, as a rule, so v0 refuses this case).

## 6. Not in this spec

- The statement file the script writes, and where. That is step 2's, against D3 and "What a statement has" in the plan.
- How a REJECT is answered. The plan's step 3 ratifies it as a rule.
- Supersession. It needs a form of its own and is left to a ratified rule.

## Open questions for the operator

Each has the agent's recommendation. None is decided.

1. **The type of your own words.** The plan has two types, definition and rule, and `"bananas are yellow" ratify` is neither. Recommendation: an own-words line may name its type after `ratify` (`"..." ratify rule`, `"..." ratify definition of <term>`), and one that names none is refused and listed in `proposals.md`, so an agent can show it back to you under a label with its type and marked terms. The alternative is a third type for a plain statement of yours.
2. **Turn headings, and hand edits.** The transcript marks turns only with `## User` and `## Claude` lines, so a reply that held such a line would split a turn, and an agent can still edit a transcript after the script writes it (one was edited last thread, to take a model name out). Recommendation: change the export script in agent-files to (a) escape any line inside a turn that would read as a turn heading, and (b) write a checksum of the turns into the transcript's header, which this script checks before reading. Redactions then happen only through the export script's map, before the checksum.
3. **Pasted text.** The export script takes off the wrapper Claude Code puts round pasted text, so a ratify line inside a pasted document reads as yours. Recommendation: the export script keeps a marker for pasted text, and this script reads no ratify line inside it.
4. **Several labels in one ratify line** (`ratify 3, 4 and 7`). Recommendation: allow it; each label is still one sentence ruled on by itself. The alternative is one label per line.
5. **Ids from the source** (section 4) rather than numbers counted across the record. Recommendation: from the source, because a count depends on the order transcripts are read in. The cost is that ids are long, so you would cite a statement from an earlier thread by its id, and from this thread by its label.
