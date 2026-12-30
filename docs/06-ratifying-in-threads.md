---
title: "Ratifying in threads, from the ground up"
status: explanatory — non-normative; spec/ratify-v0.md and the plan ratified-in-threads win on any conflict
date: 2026-12-08
---

# Ratifying in threads, from the ground up

A guide to how a statement gets into the operator's record under the plan [`ratified-in-threads`](../md/plans/2026-12-06-ratified-in-threads/ratified-in-threads.md): what the operator writes, what an agent writes, what the script `socrates ratified` does with both, and what the files it writes mean. The sample threads, the printed output and the files below are real, from running the script on two sample threads; only the commit hashes are shortened to `<commit>`. The reasons in section 7 are the script's own words.

The exact rules are in [`spec/ratify-v0.md`](../spec/ratify-v0.md). This guide explains them and decides nothing: where it and the spec differ, the spec is right and this guide is wrong.

## 1. The idea in one paragraph

The operator's record holds only sentences the operator ratified, word for word, in a conversation. An agent may propose sentences, but it can't put anything in the record, and neither can any script that reads prose and decides what was meant. The record is written afterwards by a script that does no interpreting: it looks for two exact forms of line in the conversation's transcript (the agent's labelled sentence and the operator's ratify line) and copies what they say into files. Anything that doesn't match a form exactly is conversation, and is ignored.

## 2. Words

The operator has ratified a definition of each word in the first table; it is given here in the record's words, exactly. The words in the second table are not defined in the record yet, and this guide uses them as it says.

| word | ratified definition |
|---|---|
| **thread** | A *thread* is one conversation between the operator and an agent. |
| **transcript** | A *transcript* is the saved file of a thread: the turns of the operator and the agent, without the agent's tool calls. |
| **statement** | A *statement* is a sentence with a type, such as rule or definition, whether or not it has been ratified. |
| **term** | A *term* is a word or phrase that a statement marks with single asterisks, to say that it has the meaning a definition gives it. |
| **claim** | A *claim* is what a statement says, apart from its words: two statements in different words can make the same claim. |
| **ratify** | To *ratify* a statement is, for the operator, to accept its exact words in a thread, in the form the script reads. |
| **reject** | To *reject* a statement is, for the operator, to refuse it in the thread that showed it, in the form the script reads. |
| **proposed statement** | A *proposed statement* is a statement the operator has neither ratified nor rejected. |
| **ratified statement** | A *ratified statement* is a statement the operator has ratified. |
| **rejected statement** | A *rejected statement* is a statement the operator has rejected. |
| **superseded statement** | A *superseded statement* is a ratified statement whose place a later ratified statement has taken. |
| **record** | The *record* is the set of ratified statements that are not superseded. |
| **operator** | The *operator* is the person who directs the agents and whose decisions the record holds. |
| **agent** | An *agent* is an AI model that does work for the operator. |
| **turn** | A *turn* is everything the operator or the agent says in a thread before the other speaks. |
| **rule** | A *rule* is a statement that says what MUST, MUST NOT or MAY happen. |
| **definition** | A *definition* is a statement that says what a term means. |

| word | as this guide uses it |
|---|---|
| **labelled sentence** | How an agent shows a statement in a thread: a line starting `[3]`, a number in brackets. The number is its **label**. |
| **ratify line** | A line the operator writes to rule on statements: `ratify 3`, `REJECT 3`, or own words in quotes. |

What the script adds to these, from the spec: it reads only a transcript that agent-files' export script wrote, with a checksum of its turns, so any later edit is detected. "Proposal" means a proposed statement, and survives in file and command names; one is also filed on purpose with `propose`. Nothing is filed for a rejected statement: the transcript keeps it. The record is kept one file per statement, in the archive repo's `dag/ratified/`. Supersession is not built yet (section 10).

## 3. The life of a statement

```
an agent shows it in a thread, as [n] ...
        │
        └─ the operator, later in the same thread:
              ratify n   ──► the script checks it ──► passes:  a ratified statement, in dag/ratified/
                                                  └─ refused: still open (see below)
              REJECT n   ──► a rejected statement; nothing is filed
              (nothing)  ──► still open

still open when the thread ends ──► a proposed statement, in dag/proposed/<date>/

the operator's own words, in quotes:
              "..." ratify rule        ──► checked like any ratification
              "..." propose            ──► a proposed statement, on purpose
```

A proposed statement isn't stuck. In any later thread an agent can show it again, reworded or not, under a new label; the operator rules on that, and the old proposed statement is taken out (section 5, *reshows*).

## 4. What the operator writes

Each ratify line is a line of its own, in the operator's turn, with nothing in front of it. Keywords can be in any case, and one `.` or `!` at the end is ignored, so dictation works.

| to | write | example |
|---|---|---|
| ratify what an agent showed | `ratify <labels>` | `ratify 3` · `Ratify 3, 4 and 7.` · `ratify three` |
| reject what an agent showed | `reject <label>`, then, if you like, why | `REJECT 4` · `REJECT 4 too obvious to need a rule` |
| ratify your own words as a rule | `"<words>" ratify rule` | `"A thread is one conversation." ratify rule` |
| ratify your own words as a definition | `"<words>" ratify definition of <term>` | `“A *thread* is one conversation.” Ratify definition of thread.` |
| file your own words as a proposed statement | `"<words>" propose`, with a type after it if you like | `"A *thread* is one conversation." propose` |

- Labels are numbers, or the words one to twenty. A label always means a sentence shown in **this** thread: `ratify 3` in Thursday's thread is Thursday's `[3]`, never Tuesday's.
- Each label is ruled on once. After `ratify 3` or `REJECT 3` takes effect, a second ruling on 3 is refused.
- A ratification the script refuses (section 7) doesn't count as a ruling, so the label stays open: fix what it lacked (say, ratify the definition it needs) and write `ratify 3` again.
- When you reject, what you write after the label is your reason, and it's what the agent answers when it rewords.

### Lines that look like rulings and aren't

The script reads none of these. Each is conversation, and the sentence it is about stays open.

| what was written | why it doesn't count | write instead |
|---|---|---|
| `[3] rule: A statement is ratified only by its label or its words. REJECTED` | The line starts with the copied sentence, not with `reject`. | `REJECT 3` |
| `I'd ratify 2 once it says folder` | It doesn't start with `ratify`. | Say what to change; the agent shows it again; then `ratify` its new label. |
| `yes, go with all five` | Agreement in prose ratifies nothing. | Ask the agent for the labels, then `ratify 1, 2, 3, 4 and 5`. |
| `ratify 3` inside a code block, or inside text you pasted | Code blocks and pasted text are not read. | Write it outside them. |
| `"An untyped "…" ratify would still be refused, with the refusal on file." - meaning, filed as proposed?` | Own words end at the **last** quote mark on the line, and that one isn't followed by `ratify`. Quoting the agent is safe. | — |
| `"Bananas are yellow." ratify` | This one **is** read, but it names no type: it is refused, and filed as a proposed statement with the refusal. | `"Bananas are yellow." ratify rule`, or `"Bananas are yellow." propose` if you meant to file it. |

## 5. What an agent writes

A labelled sentence is one line, in the agent's turn, outside any code block:

```
[<label>] <type>[, <clauses>]: <words>
```

- **Type:** `rule`, or `definition of *<term>*` for the term it defines.
- **Words:** everything after the first `: `. Copied exactly into the file. They may not hold `**` or a backtick.
- **Marked terms:** `*term*` in the words. Each must already have a definition in the record, except the term a definition defines.
- **Clauses**, each optional, in any order, items separated by `, `:

### rests on

The statements this one depends on, by id. A statement can't be ratified until everything it rests on is in the record. `#2` is short for label 2 of the same thread; a statement from another thread is named by its full id, `2026-12-08_tue#1`.

```
[3] rule, rests on #2: A *statement* in the *record* never changes.
```

### found in

Where the statement was decided, when that isn't the line that shows it. A statement shown at the moment it is decided has no `found in`: its file already links there. There are two kinds of place, and several may be named.

**An earlier thread:** the transcript's name without `.md`, `#L`, and the line number. It's for an audit: an agent reading an old thread finds a decision made in prose that no one labelled, and shows it as a statement pointing back at where it was decided.

```
[3] rule, found in 2026-12-08_tue#L26: A *statement* is ratified only by its label or its words.
```

The script checks that exactly one committed file has that name, that it hasn't changed since it was committed, and that it has that line.

**Earlier in the same thread:** words copied from the earlier line, in quotes. While a thread runs, its transcript doesn't exist yet, so there are no line numbers to cite; the words are there, and the script finds them. It's for the end of a thread, when the agent shows as statements the decisions made in prose along the way:

```
[1] rule, found in "go with your recommendations": Ids come from the source.
```

Exactly one line before the turn that shows the sentence must hold the words, or the ratification is refused; if several do, quote more of the line. The words may not hold a colon or `, `, which end the header.

In both kinds the script doesn't check that the place says what the sentence says; that would take judgment. The ratified statement's file gets a `found_in:` link to the line.

### reshows

The proposed statement this one shows again, by the id in its file. It is how a proposed statement from an earlier thread comes back to be ruled on:

1. On Tuesday the agent shows `[2] definition of *record*: The *record* is the set of ratified *statement*s.` The operator doesn't rule on it, so when Tuesday's thread is archived it is filed as a proposed statement with the id `2026-12-08_tue#2`.
2. On Thursday the agent wants it ruled on, with one word changed. It can't be ratified as Tuesday's `2`, because labels belong to their thread. So the agent shows it again under a Thursday label, and says which proposed statement it replaces:

   ```
   [1] definition of *record*, reshows 2026-12-08_tue#2: The *record* is the folder of ratified *statement*s.
   ```
3. When Thursday's thread is archived and the script runs, Tuesday's proposed statement is removed, because Thursday's showing replaces it. That happens whatever the operator did with Thursday's `[1]`: if it was ratified, its file says `reshows: [2026-12-08_tue#2]`, so the record still leads back to Tuesday; if it was left open, Thursday's `[1]` becomes the proposed statement in its place.

Without `reshows`, Tuesday's proposed statement would stay in `dag/proposed/` after Thursday's was ratified, unless the words were exactly the same (section 8).

## 6. After the thread: the script

At the end of a thread, the thread is archived (agent-files' `archive-thread`, which writes the transcript with its checksum) and committed. Then, from the archive repo's root (its PROCEDURE PROC-5):

```
socrates ratified --record dag/ratified --proposed dag/proposed <the transcript>
```

Here is Tuesday's thread, as the transcript has it (line numbers on the left):

```
14  [1] definition of *statement*: A *statement* is a sentence with a type, rule or definition, at any stage.
15  [2] definition of *record*: The *record* is the set of ratified *statement*s.
16  [3] rule, rests on #2: A *statement* in the *record* never changes.
17  [4] rule, rests on #1: Every *statement* is shown before it is ratified.
18
19  ## User (09:05)
20
21  ratify 1
22  ratify 3
23  REJECT 4 too obvious to need a rule
24  "A *thread* is one conversation." propose
25  "Bananas are yellow." ratify
26  I'd ratify 2 once it says folder
```

And what the script printed:

```
wrote dag/ratified/2026-12-08_tue/1.md
proposed dag/proposed/2026-12-08/2026-12-08_tue-2.md
proposed dag/proposed/2026-12-08/2026-12-08_tue-3.md
proposed dag/proposed/2026-12-08/2026-12-08_tue-t3-2.md
proposed dag/proposed/2026-12-08/2026-12-08_tue-t3.md
refused 2026/12/2026-12-08/outputs/tue/2026-12-08_tue.md:22: ratify 3: 3: rests on 2026-12-08_tue#2, not in the record
refused 2026/12/2026-12-08/outputs/tue/2026-12-08_tue.md:25: "Bananas are yellow." ratify: names no type: write `ratify rule` or `ratify definition of <term>`, or `propose` to file it as a proposal
1 statements in the record, 1 new
```

Line by line:

- `1` was ratified: one statement in the record.
- `2` was never ruled on (line 26 is conversation): proposed.
- `3` was ratified on line 22 but refused, because it rests on `2`, which isn't in the record: proposed, with the refusal in its file.
- `4` was rejected: nothing is filed.
- Line 24, own words with `propose`: proposed, on purpose. Its id is `t3`, turn 3 of the thread.
- Line 25, own words with no type: refused, and proposed with the refusal. It is the second own-words line in turn 3, so its id is `t3-2`.

Each run prints the refusals of the transcripts named on its command line; a run with none named (as `--check`) prints all of them.

### A ratified statement's file

`dag/ratified/2026-12-08_tue/1.md`:

```
---
id: 2026-12-08_tue#1
type: definition
term: statement
rests_on: []
terms: [statement]
worded_by: agent
date: 2026-12-08
transcript: 2026/12/2026-12-08/outputs/tue/2026-12-08_tue.md
line: 21
shown: 14
source: https://github.com/<owner>/<repo>/blob/<commit>/2026/12/2026-12-08/outputs/tue/2026-12-08_tue.md?plain=1#L21
---

A *statement* is a sentence with a type, rule or definition, at any stage.
```

| field | means |
|---|---|
| `id` | The transcript's name, `#`, and the label (or `t<turn>` for own words). Never reused. |
| `type`, `term` | Rule or definition; a definition's term. |
| `rests_on` | The ids it depends on. |
| `terms` | The terms its words mark. |
| `worded_by` | `agent` (a labelled sentence) or `operator` (own words). |
| `date` | The day of the turn that ratified it. |
| `transcript`, `line` | The transcript, and the line of the ratify line. |
| `shown` | The line where the agent showed it (agent-worded only). |
| `source` | A link to the ratify line, pinned to the commit of the transcript. |
| `found_in`, `reshows` | Only when its labelled sentence had those clauses (section 5). |

A ratified statement's file is written once and never rewritten.

### A proposed statement's file

`dag/proposed/2026-12-08/2026-12-08_tue-t3-2.md`:

```
---
id: 2026-12-08_tue#t3-2
type: none
rests_on: []
terms: []
worded_by: operator
date: 2026-12-08
transcript: 2026/12/2026-12-08/outputs/tue/2026-12-08_tue.md
line: 25
source: https://github.com/<owner>/<repo>/blob/<commit>/2026/12/2026-12-08/outputs/tue/2026-12-08_tue.md?plain=1#L25
refused:
  - "line 25: names no type: write `ratify rule` or `ratify definition of <term>`, or `propose` to file it as a proposal"
---

Bananas are yellow.
```

The same fields as a ratified statement's, with three differences:

- **The folder** is the day the statement was shown, and the file name is the transcript's name and the label. So a proposed statement doesn't sit beside its thread; its `transcript`, `line` and `source` are what lead back to it.
- **`line` and `source`** point at the line that showed it (the labelled sentence, or the own-words line), not at a ratify line.
- **`refused:`** is a list with one entry for each time someone tried to ratify it and the script refused. Each entry is the line number of that ratify line and the reason, in the script's fixed words for that kind of refusal (section 7). A statement no one tried to ratify has no `refused:` field at all (except one whose label was shown twice in its thread, which carries that from the start). Tuesday's `2` (never ruled on) has none; Tuesday's `3` has one entry:

  ```
  refused:
    - "line 22: rests on 2026-12-08_tue#2, not in the record"
  ```

`type: none` means own words that named no type. The script rewrites proposed statements' files each run, so they always match the transcripts.

## 7. Why a ratification is refused

A refusal stops only that one ratification. The script prints it as `refused <transcript>:<line>: <the line>: <reason>`, with the label before the reason when the line names labels (`ratify 3: 3: rests on ...`), and writes the reason into the statement's proposed file. The reasons, in the script's words:

| | when | the reason given |
|---|---|---|
| 1 | the label wasn't shown earlier in the thread, or was shown twice | `label never shown earlier in the thread` · `label shown twice in the thread` |
| 2 | the label was already ruled on | `already ratified` · `already rejected` |
| 3 | it rests on something not in the record | `rests on 2026-12-08_tue#2, not in the record` |
| 4 | it marks a term the record doesn't define | `marks *thread*, which has no definition in the record` |
| 5 | it defines a term the record already defines | `*record* is already defined, by 2026-12-10_thu#1` |
| 6 | own words with no type; or words with `**` or a backtick | `names no type: write ...` · `its words hold bold (**)` · `its words hold a backtick` |
| 7 | a `found in` place can't be checked | `found in x#L9: no committed file x.md in the repository` · `found in 2026-12-08_tue#L99: .../2026-12-08_tue.md has no line 99` · `found in "yes": 2 lines before its turn hold it; quote more of the line` · `found in "never said": no line before its turn holds it` |
| 8 | it `reshows` something that isn't an open proposed statement from an earlier thread | `reshows 2026-12-08_tue#9, not a proposal open in an earlier thread` |

`"..." propose` with a type the script can't read (`propose banana`) is refused too, with `names a type that is neither rule nor definition of <term>`, and the words are still filed.

## 8. Across threads

Thursday's thread:

```
12  [1] definition of *record*, reshows 2026-12-08_tue#2: The *record* is the folder of ratified *statement*s.
13  [2] rule, rests on #1: A *statement* in the *record* never changes.
14  [3] rule, found in 2026-12-08_tue#L26: A *statement* is ratified only by its label or its words.
15
16  ## User (14:10)
17
18  ratify one and two
19  [3] rule: A statement is ratified only by its label or its words. REJECTED
```

What the script printed:

```
wrote dag/ratified/2026-12-10_thu/1.md
wrote dag/ratified/2026-12-10_thu/2.md
proposed dag/proposed/2026-12-10/2026-12-10_thu-3.md
removed dag/proposed/2026-12-08/2026-12-08_tue-2.md: shown again, as 2026-12-10_thu#1
removed dag/proposed/2026-12-08/2026-12-08_tue-3.md: its words are already in the record, as 2026-12-10_thu#2
3 statements in the record, 2 new
```

- Thursday's `1` reshows Tuesday's `2` and was ratified, so Tuesday's `2` is removed: *shown again*.
- Thursday's `2` has exactly the words and type of Tuesday's `3`, now ratified, so Tuesday's `3` is removed: *already in the record*. This happens only for the exact same words and type. Two wordings of the same claim are different to the script; telling that they make the same claim takes judgment, which is a reviewer's job, not the script's.
- Thursday's `3` was not rejected (line 19 starts with the copied sentence, not with `reject`), so it is proposed, with `found_in:` linking to Tuesday's line 26.
- Tuesday's own words, `t3` and `t3-2`, are still proposed.

A proposed statement is also removed when a later turn of its **own** thread ratifies or rejects it, if the script had run before that turn (a thread archived, then continued and archived again): *ruled on in its thread*.

## 9. The check

```
socrates ratified --record dag/ratified --proposed dag/proposed --check
```

writes nothing. It derives every ratified statement again from its transcript and fails if any file differs, if a transcript no longer matches its checksum, or if a link's commit doesn't hold its line. It also lists proposed statements whose files are out of date, without failing: they aren't the record.

## 10. Not built yet: supersession

A ratified statement never changes. To change one, a new statement takes its place: it is *superseded*. The operator has set how, and the script will do it once the rules are ratified (the spec's section 7). Until then, nothing is superseded, and a second definition of a term is refused. How it will work:

- The agent shows the new statement with `supersedes <id>`, naming the ratified statement it replaces. When it is ratified, the old statement's file leaves `dag/ratified/`, so the folder holds only what is in force, and a clone with no history shows the current rules and nothing else.
- Nothing is lost. The old statement's words are still in its transcript, which is never edited, and the script derives it from there on every run. The new statement's file says `supersedes: [<id>]` and links to the old one's ratify line.
- What was built on the old one stays, and is listed. Say *B* rests on *X*, and *X* is superseded by *X′*. *B* stays in the record, unchanged, and every run prints a line saying *B* rests on *X*, superseded by *X′*, until a statement superseding *B*, resting on *X′*, is ratified. The same goes for every statement that marks the term a superseded definition defined: its words now mean what the new definition says, so it is listed for review too.
- Showing *B* again with the same words, to rest it on *X′*, is not refused as a repeat, because it supersedes *B*.
- Nothing new may rest on a superseded statement.

## 11. Where things are

- The record: the archive repo's `dag/ratified/<transcript>/<label>.md`.
- Proposed statements: the archive repo's `dag/proposed/<date>/<transcript>-<label>.md`. The same folders hold the nodes socrates' earlier commands wrote; they name no transcript, and the script leaves them alone.
- The rules: [`spec/ratify-v0.md`](../spec/ratify-v0.md) (normative), the plan [`ratified-in-threads`](../md/plans/2026-12-06-ratified-in-threads/ratified-in-threads.md), and the archive repo's POLICY P25 to P28 and PROCEDURE PROC-5.
- The script: [`lib/socrates/ratified.ex`](../lib/socrates/ratified.ex); its tests, [`test/ratified_test.exs`](../test/ratified_test.exs).
