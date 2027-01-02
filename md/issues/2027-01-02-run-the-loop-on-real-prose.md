# Run the store's loop on real prose, or drop the plan to

> Status: open · waits on the operator

The plan [run-the-loop-on-real-prose](../plans/2026-08-05-run-the-loop-on-real-prose/run-the-loop-on-real-prose.md) says to stop building and to run the store commands' loop, live, on dense prose the operator needs to understand: `intake`, then ratify or reject each statement. An agent filed it on 2026-08-05 as advice. None of it has been done: no live `intake` has been run from the built program (acceptance step 6 of plan 0001 is still pending in `plans/0001-build-notes.md`), and `/.socrates/` is still git-ignored, so the repo's own store was never started.

Since then the plan [ratified-in-threads](../plans/2026-12-06-ratified-in-threads/ratified-in-threads.md) was accepted. Under it a statement enters a record only when the operator ratifies its exact words in a thread. The plan here is older, and is about the store commands, which that plan leaves in the program. So the first step is a ruling.

In order:

1. **(operator)** Say whether the store's loop is still to be tried on real prose. If not, the plan's status line becomes `dropped`, with the reason, and this issue is closed.
2. **(operator)** If so, walk the plan. Each step needs him: the live run needs his API key, a statement is ratified only by him, and the question is whether the loop helps him read.
   1. Run one live `intake` from the built program in a scratch store (the plan's section 0), and note the result in `plans/0001-build-notes.md` under Acceptance.
   2. Start the repo's own store and write the first definitions (section 1).
   3. Run one slice from each of three kinds of text, in one sitting each: familiar, his own backlog, and dense prose he did not write (section 2). Keep a line for each clarification event (section 4).
   4. At the end of the week, answer the plan's three questions from the journal (sections 3 and 7): were the decompositions faithful, did ratifying stay at reading pace, and did it beat careful reading on the text he did not write.
3. **(agent)** Write down what he found, and set the plan's status line to what he ruled.

Done when the plan's status line is `done` or `dropped`, and says why.
