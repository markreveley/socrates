# Ratify the first rules, then build supersession

> Status: open · waits on the operator

The plan is [`ratified-in-threads`](../plans/2026-12-06-ratified-in-threads/ratified-in-threads.md). The definitions are ratified; what is left are rules, which may mark only terms the record defines. In order:

1. **(operator, with an agent)** Ratify the rest of the first statements in a thread (the plan's step 3). Start the thread with [`prompt.md`](../../prompt.md). The forms are in `spec/ratify-v0.md`, and `docs/06-ratifying-in-threads.md` explains them with examples. In groups, each followed by the ratify line to write:
   - the plan's D1 to D9 as rules, and the archive repo's rules for the record (its POLICY P25 to P28, PROCEDURE PROC-5), among them two the operator has asked for: ratifications are read only from a transcript whose checksum matches its turns; a ratification the script refuses does not count as one;
   - the proposed statement "No two statements in the record make the same claim", shown again with `reshows` as three rules: the intent; the script refusing a repeat of a ratified statement's exact words and type, unless it supersedes it; a review agent showing pairs that make the same claim, for the operator to rule on;
   - supersession, as the spec's section 7 sets it.

   The record is the archive repo's `dag/ratified/`. The thread ends as its rules say: it is archived with `archive-thread`'s script, so its transcript carries the checksum, and an agent runs `socrates ratified --record dag/ratified --proposed dag/proposed <the transcript>` there and commits what it writes. `legalredline-pro`, which the operator had ratified under the earlier commands, is among the nodes kept outside the record and is ratified again if wanted.
2. **(agent)** Once item 1 has ratified the supersession rules, build them in `socrates ratified` as ratified (the spec's section 7 has the form): the `supersedes` clause, the superseded file leaving the record's folder, the list of statements resting on a superseded one or marking its term, and the repeat refusal with its exemption, if that rule is ratified too. Then move section 7's text into the spec's body and section 10 of `docs/06` into its other sections.

One rule for a later thread: whether a link pins a commit. repo-template has an open issue on where that convention is written, and one of its answers is to ratify it as a statement here.

Done when the rules are in the record and `socrates ratified` does what the supersession rules say.
