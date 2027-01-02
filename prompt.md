# Prompt for the next ratification thread

Paste this to start the thread that does item 1 of [the issue on the first rules](md/issues/2027-01-01-ratify-the-first-rules.md).

/start in socrates. This thread does item 1 of md/issues/2027-01-01-ratify-the-first-rules.md: ratify the rules, starting with the plan's D1 to D9.

Before you show me anything:
1. Check this session's log is on disk: `ls ~/.claude/projects/*/$CLAUDE_CODE_SESSION_ID.jsonl`. If it isn't, stop and tell me.
2. Read spec/ratify-v0.md in full, PROC-5 in direction's md/governance/PROCEDURE.md, and the 17 definitions in direction's dag/ratified/.

Then draft each rule as one labelled sentence, one thing per sentence. Use the form "[n] rule: <words>", or "[n] rule, rests on <id>: <words>" if it rests on another statement. Mark with single asterisks only terms the record defines. If a rule needs a term the record doesn't define, tell me, and don't mark it. Show the lines as plain lines in your reply, each on its own, with no code block, list, bold or backticks. After them, give me the ratify line, and say how to reject one. Reworded sentences take the next unused number; never reuse one. Agreement in prose ratifies nothing: ask me for the ratify line.

Include the two rules I asked to keep: ratifications are read only from a transcript whose checksum matches its turns; a ratification the script refuses does not count as one.

When I've ruled on a group, ask whether to go on or stop. When we stop: /archive-thread, then run socrates ratified in direction, commit, and tell me what it wrote and refused. Then /end.
