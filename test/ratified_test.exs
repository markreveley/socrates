defmodule Socrates.RatifiedTest do
  @moduledoc """
  `socrates ratified` (spec/ratify-v0.md), run from the command line: each
  test starts a separate `elixir` process that calls the escript's own entry
  point, `Socrates.CLI.main/1`, with the arguments a person would type, in a
  git repository made for the test. Nothing here calls a module directly.
  """

  use ExUnit.Case, async: true

  @moduletag :tmp_dir

  ## Running the command

  defp socrates(dir, args) do
    ebins = Path.wildcard(Path.join(Mix.Project.build_path(), "lib/*/ebin"))
    pa = Enum.flat_map(ebins, &["-pa", &1])

    {out, code} =
      System.cmd(System.find_executable("elixir"), pa ++ ["-e", "Socrates.CLI.main(System.argv())" | args],
        cd: dir,
        stderr_to_stdout: true,
        env: [{"ELIXIR_ERL_OPTIONS", "+fnu"}, {"LANG", "C.UTF-8"}]
      )

    {code, out}
  end

  defp git(dir, args) do
    {out, 0} = System.cmd("git", args, cd: dir, stderr_to_stdout: true)
    out
  end

  defp repo(dir) do
    git(dir, ["init", "-q", "-b", "main"])
    git(dir, ["config", "user.email", "t@example.com"])
    git(dir, ["config", "user.name", "t"])
    git(dir, ["remote", "add", "origin", "https://github.com/owner/rec.git"])
    dir
  end

  defp commit(dir) do
    git(dir, ["add", "-A"])
    git(dir, ["commit", "-q", "-m", "x"])
    String.trim(git(dir, ["rev-parse", "HEAD"]))
  end

  # A transcript as agent-files' export script writes one. Turns are
  # {:user, "HH:MM" | "YYYY-MM-DD HH:MM", text} or {:claude, text}.
  defp transcript(turns, opts \\ []) do
    body =
      turns
      |> Enum.map(fn
        {:user, at, text} -> "## User (#{at})\n\n#{text}\n"
        {:claude, text} -> "## Claude\n\n#{text}\n"
      end)
      |> Enum.join("\n")

    sum = :crypto.hash(:sha256, body) |> Base.encode16(case: :lower)
    sum_line = if Keyword.get(opts, :checksum, true), do: "- turns: sha256:#{sum}\n", else: ""

    "# T: Conversation Transcript\n\n*From Claude Code's session transcript.*\n\n- session: s\n- repo: rec\n#{sum_line}\n" <>
      body
  end

  defp put(dir, rel, content) do
    path = Path.join(dir, rel)
    File.mkdir_p!(Path.dirname(path))
    File.write!(path, content)
    rel
  end

  @t1 "2026/12/2026-12-07/outputs/defs/2026-12-07_first-definitions.md"
  @stem "2026-12-07_first-definitions"

  defp statement(dir, name), do: File.read!(Path.join([dir, "record", @stem, name <> ".md"]))
  defp statement?(dir, name), do: File.exists?(Path.join([dir, "record", @stem, name <> ".md"]))
  defp proposals(dir), do: Path.wildcard(Path.join(dir, "proposed/**/*.md")) |> Enum.sort() |> Enum.map_join(&File.read!/1)
  defp proposal(dir, date, key), do: File.read!(Path.join([dir, "proposed", date, "#{@stem}-#{key}.md"]))
  defp proposal?(dir, date, key), do: File.exists?(Path.join([dir, "proposed", date, "#{@stem}-#{key}.md"]))

  defp run_one(dir, turns) do
    repo(dir)
    put(dir, @t1, transcript(turns))
    sha = commit(dir)
    {code, out} = socrates(dir, ["ratified", "--record", "record", "--proposed", "proposed", @t1])
    {code, out, sha}
  end

  @def1 "[1] definition of *ratify*: To *ratify* a sentence is to write a ratify line that names it, in a thread."
  @rule2 "[2] rule, rests on #1: A sentence MUST be *ratify*-ed before it is built on."

  ## The two forms

  test "own words with a type become a statement, worded by the operator", %{tmp_dir: dir} do
    {0, _out, sha} =
      run_one(dir, [
        {:claude, "Say it in your own words."},
        {:user, "2026-12-07 09:26", "“A thread is one conversation.” Ratify definition of Thread."}
      ])

    assert statement(dir, "t2") == """
           ---
           id: #{@stem}#t2
           type: definition
           term: thread
           rests_on: []
           terms: []
           worded_by: operator
           date: 2026-12-07
           transcript: #{@t1}
           line: 15
           source: https://github.com/owner/rec/blob/#{sha}/#{@t1}?plain=1#L15
           ---

           A thread is one conversation.
           """
  end

  test "a labelled sentence ratified by label, with what it rests on and the terms it marks", %{tmp_dir: dir} do
    {0, _out, sha} =
      run_one(dir, [
        {:claude, "Two to ratify:\n\n#{@def1}\n#{@rule2}"},
        {:user, "2026-12-07 09:26", "ratify 1, 2"}
      ])

    assert statement(dir, "2") == """
           ---
           id: #{@stem}#2
           type: rule
           rests_on: [#{@stem}#1]
           terms: [ratify]
           worded_by: agent
           date: 2026-12-07
           transcript: #{@t1}
           line: 18
           shown: 14
           source: https://github.com/owner/rec/blob/#{sha}/#{@t1}?plain=1#L18
           ---

           A sentence MUST be *ratify*-ed before it is built on.
           """

    assert statement(dir, "1") =~ "type: definition\nterm: ratify\n"
  end

  test "dictation: any case, a trailing full stop, number words, and 'and'", %{tmp_dir: dir} do
    {0, _, _} =
      run_one(dir, [
        {:claude, "[1] rule: A *x* MAY be.\n[2] definition of *x*: An *x* is a thing.\n[3] rule: Nothing MAY change."},
        {:user, "2026-12-07 09:26", "Ratify two and one.\nRATIFY THREE!"}
      ])

    assert statement?(dir, "1") and statement?(dir, "2") and statement?(dir, "3")
  end

  test "several labels in one line are taken in the order written", %{tmp_dir: dir} do
    {0, out, _} =
      run_one(dir, [{:claude, "#{@def1}\n#{@rule2}"}, {:user, "2026-12-07 09:26", "ratify 2, 1"}])

    refute statement?(dir, "2")
    assert statement?(dir, "1")
    assert out =~ "not in the record"
  end

  test "a line that is not exactly a form is conversation", %{tmp_dir: dir} do
    {0, _, _} =
      run_one(dir, [
        {:claude, @def1},
        {:user, "2026-12-07 09:26", "I'd ratify 1 once it's reworded\nratify the plan\n- ratify 1"}
      ])

    refute statement?(dir, "1")
    refute proposals(dir) =~ "refused:"
    assert proposal(dir, "2026-12-07", "1") =~ "To *ratify* a sentence"
  end

  ## Where each form counts

  test "code fences, pasted text, and the wrong kind of turn are not read", %{tmp_dir: dir} do
    {0, out, _} =
      run_one(dir, [
        {:claude, "```\n[1] rule: In a fence MAY be.\n```\n\"own\" ratify rule\n[2] rule: Shown MAY be."},
        {:user, "2026-12-07 09:26",
         "[3] rule: Typed by the operator MAY be.\n```\nratify 2\n```\n<!-- pasted -->\nratify 2\n\"pasted\" ratify rule\n<!-- /pasted -->\nratify 3"}
      ])

    refute statement?(dir, "1")
    refute statement?(dir, "2")
    refute statement?(dir, "3")
    refute File.exists?(Path.join([dir, "record", @stem, "t1.md"]))
    refute File.exists?(Path.join([dir, "record", @stem, "t2.md"]))
    assert out =~ "never shown"
    assert proposal(dir, "2026-12-07", "2") =~ "Shown MAY be."
    refute proposal?(dir, "2026-12-07", "1")
  end

  test "an escaped heading inside a turn does not start a turn", %{tmp_dir: dir} do
    {0, _, _} =
      run_one(dir, [
        {:claude, "[1] rule: One MAY be.\n\\## User (09:00)\nratify 1"},
        {:user, "2026-12-07 09:26", "ok"}
      ])

    refute statement?(dir, "1")
  end

  ## Refusals

  test "own words that name no type are refused and listed", %{tmp_dir: dir} do
    {0, out, _} = run_one(dir, [{:claude, "Hi."}, {:user, "2026-12-07 09:26", "\"bananas are yellow\" ratify"}])
    refute File.exists?(Path.join([dir, "record", @stem, "t2.md"]))
    assert out =~ "names no type"
    assert proposal(dir, "2026-12-07", "t2") =~ ~s(type: none\n)
    assert proposal(dir, "2026-12-07", "t2") =~ "names no type"
    assert proposal(dir, "2026-12-07", "t2") =~ "worded_by: operator"
  end

  test "a label never shown, or shown only later, is refused", %{tmp_dir: dir} do
    {0, out, _} =
      run_one(dir, [{:user, "2026-12-07 09:20", "ratify 1"}, {:claude, "[1] rule: Late MAY be."}])

    refute statement?(dir, "1")
    assert out =~ "never shown"
  end

  test "a label shown twice is refused", %{tmp_dir: dir} do
    {0, out, _} =
      run_one(dir, [
        {:claude, "[1] rule: First MAY be.\n[1] rule: Second MAY be."},
        {:user, "2026-12-07 09:26", "ratify 1"}
      ])

    refute statement?(dir, "1")
    assert out =~ "shown twice"
  end

  test "a label is ruled on once, and a rejection is final", %{tmp_dir: dir} do
    {0, out, _} =
      run_one(dir, [
        {:claude, "[1] rule: One MAY be."},
        {:user, "2026-12-07 09:26", "REJECT 1 say it plainly\nratify 1"}
      ])

    refute statement?(dir, "1")
    assert out =~ "already rejected"
    assert proposals(dir) == ""
  end

  test "a refused ratification leaves the label open", %{tmp_dir: dir} do
    {0, _, _} =
      run_one(dir, [
        {:claude, "#{@def1}\n#{@rule2}"},
        {:user, "2026-12-07 09:26", "ratify 2"},
        {:claude, "2 rests on 1."},
        {:user, "09:30", "ratify 1\nratify 2"}
      ])

    assert statement?(dir, "1") and statement?(dir, "2")
  end

  test "a marked term with no definition is refused", %{tmp_dir: dir} do
    {0, out, _} =
      run_one(dir, [{:claude, "[1] rule: A *widget* MAY be."}, {:user, "2026-12-07 09:26", "ratify 1"}])

    refute statement?(dir, "1")
    assert out =~ "widget"
  end

  test "resting on an id not in the record is refused", %{tmp_dir: dir} do
    {0, out, _} =
      run_one(dir, [{:claude, "[1] rule, rests on #9: One MAY be."}, {:user, "2026-12-07 09:26", "ratify 1"}])

    refute statement?(dir, "1")
    assert out =~ "#{@stem}#9"
  end

  test "a second definition of a term is refused", %{tmp_dir: dir} do
    {0, out, _} =
      run_one(dir, [
        {:claude, "[1] definition of *x*: An *x* is one thing.\n[2] definition of *X*: An *x* is another."},
        {:user, "2026-12-07 09:26", "ratify 1, 2"}
      ])

    assert statement?(dir, "1")
    refute statement?(dir, "2")
    assert out =~ "already defined"
  end

  test "words holding bold or a backtick are refused", %{tmp_dir: dir} do
    {0, out, _} =
      run_one(dir, [{:claude, "[1] rule: A **bold** MAY be.\n[2] rule: A `tick` MAY be."}, {:user, "2026-12-07 09:26", "ratify 1, 2"}])

    refute statement?(dir, "1")
    refute statement?(dir, "2")
    assert out =~ "bold"
  end

  ## Ids, proposals, order

  test "a second own-words line in a turn gets its own id", %{tmp_dir: dir} do
    {0, _, _} =
      run_one(dir, [{:user, "2026-12-07 09:26", "\"One MAY be.\" ratify rule\n\"Two MAY be.\" ratify rule"}])

    assert statement(dir, "t1") =~ "One MAY be."
    assert statement(dir, "t1-2") =~ "Two MAY be."
  end

  test "the proposals hold what was neither ratified nor rejected", %{tmp_dir: dir} do
    {0, _, _} =
      run_one(dir, [
        {:claude, "[1] rule: One MAY be.\n[2] rule: Two MAY be.\n[3] rule: Three MAY be."},
        {:user, "2026-12-07 09:26", "ratify 1\nreject 2"}
      ])

    assert proposal(dir, "2026-12-07", "3") =~ "Three MAY be."
    refute proposal?(dir, "2026-12-07", "1")
    refute proposal?(dir, "2026-12-07", "2")
  end

  test "a proposal is filed by the day it was shown, and points to its thread", %{tmp_dir: dir} do
    {0, _, sha} =
      run_one(dir, [
        {:user, "2026-12-06 23:50", "Hi."},
        {:claude, "Hello."},
        {:user, "2026-12-07 00:05", "Show me two."},
        {:claude, "#{@def1}\n#{@rule2}"},
        {:user, "00:10", "ratify 2"}
      ])

    assert proposal(dir, "2026-12-07", "2") == """
           ---
           id: #{@stem}#2
           type: rule
           rests_on: [#{@stem}#1]
           terms: [ratify]
           worded_by: agent
           date: 2026-12-07
           transcript: #{@t1}
           line: 24
           source: https://github.com/owner/rec/blob/#{sha}/#{@t1}?plain=1#L24
           refused:
             - "line 28: rests on #{@stem}#1, not in the record"
           ---

           A sentence MUST be *ratify*-ed before it is built on.
           """
  end

  test "a proposal ratified once the thread goes on is taken out of the proposals", %{tmp_dir: dir} do
    repo(dir)
    put(dir, @t1, transcript([{:claude, @def1}, {:user, "2026-12-07 09:26", "let me think"}]))
    commit(dir)
    {0, _} = socrates(dir, ["ratified", "--record", "record", "--proposed", "proposed", @t1])
    assert proposal?(dir, "2026-12-07", "1")
    commit(dir)

    put(dir, @t1, transcript([{:claude, @def1}, {:user, "2026-12-07 09:26", "let me think"}, {:claude, "Take your time."}, {:user, "09:40", "ratify 1"}]))
    commit(dir)
    {0, out} = socrates(dir, ["ratified", "--record", "record", "--proposed", "proposed", @t1])
    assert statement?(dir, "1")
    refute proposal?(dir, "2026-12-07", "1")
    assert out =~ "ruled on in its thread"
  end

  test "nodes in the proposals' folders that name no transcript are left alone", %{tmp_dir: dir} do
    repo(dir)
    put(dir, "proposed/2026-12-03/old.md", "---\nid: def:old\ntype: definition\n---\nAn old node.\n")
    put(dir, @t1, transcript([{:claude, @def1}, {:user, "2026-12-07 09:26", "hm"}]))
    commit(dir)
    {0, _} = socrates(dir, ["ratified", "--record", "record", "--proposed", "proposed", @t1])
    assert File.read!(Path.join(dir, "proposed/2026-12-03/old.md")) =~ "An old node."
  end

  test "transcripts are read in the order of their first turn, not as given", %{tmp_dir: dir} do
    repo(dir)
    later = put(dir, "a/2026-12-08_later.md", transcript([{:claude, "[1] rule: A *y* MAY be."}, {:user, "2026-12-08 08:00", "ratify 1"}]))
    earlier = put(dir, "b/2026-12-07_earlier.md", transcript([{:claude, "[1] definition of *y*: A *y* is."}, {:user, "2026-12-07 08:00", "ratify 1"}]))
    commit(dir)
    {0, _} = socrates(dir, ["ratified", "--record", "record", "--proposed", "proposed", later, earlier])
    assert File.exists?(Path.join(dir, "record/2026-12-08_later/1.md"))
  end

  test "a statement from an earlier thread is cited by its id", %{tmp_dir: dir} do
    repo(dir)
    a = put(dir, "a/2026-12-07_a.md", transcript([{:claude, "[1] definition of *y*: A *y* is."}, {:user, "2026-12-07 08:00", "ratify 1"}]))
    b = put(dir, "b/2026-12-08_b.md", transcript([{:claude, "[4] rule, rests on 2026-12-07_a#1: A *y* MAY be."}, {:user, "2026-12-08 08:00", "ratify 4"}]))
    commit(dir)
    {0, _} = socrates(dir, ["ratified", "--record", "record", "--proposed", "proposed", a, b])
    assert File.read!(Path.join(dir, "record/2026-12-08_b/4.md")) =~ "rests_on: [2026-12-07_a#1]"
  end

  ## Filing on purpose, citing where it was found, showing again

  @t2 "2026/12/2026-12-08/outputs/more/2026-12-08_more.md"
  @stem2 "2026-12-08_more"

  defp ratified(dir, args \\ []), do: socrates(dir, ["ratified", "--record", "record", "--proposed", "proposed" | args])

  test "own words with propose are filed as a proposal, with no refusal", %{tmp_dir: dir} do
    {0, out, _} = run_one(dir, [{:user, "2026-12-07 09:26", "\"A *widget* MAY wait.\" propose"}])
    refute out =~ "refused"
    p = proposal(dir, "2026-12-07", "t1")
    assert p =~ "type: none\n"
    assert p =~ "terms: [widget]"
    assert p =~ "worded_by: operator"
    refute p =~ "refused:"
    refute statement?(dir, "t1")
  end

  test "propose may name a type, and the terms need no definition yet", %{tmp_dir: dir} do
    {0, out, _} = run_one(dir, [{:user, "2026-12-07 09:26", "“A *widget* MAY wait.” Propose rule.\n\"One MAY wait.\" propose rule"}])
    assert proposal(dir, "2026-12-07", "t1") =~ "type: rule\n"
    assert proposal(dir, "2026-12-07", "t1-2") =~ "type: rule\n"
    refute statement?(dir, "t1-2")
    refute out =~ "refused"
  end

  test "propose with a type it cannot read is refused, and still filed", %{tmp_dir: dir} do
    {0, out, _} = run_one(dir, [{:user, "2026-12-07 09:26", "\"A widget MAY wait.\" propose banana"}])
    assert out =~ "refused"
    assert proposal(dir, "2026-12-07", "t1") =~ "neither rule nor definition"
  end

  test "a quote mark after ratify means the line is not a ratify line: the operator quoting the agent", %{tmp_dir: dir} do
    {0, out, _} = run_one(dir, [{:user, "2026-12-07 09:26", "\"An untyped \"…\" ratify would still be refused, with the refusal on file.\" - meaning, filed as proposed?"}])
    refute out =~ "refused"
    assert proposals(dir) == ""
  end

  test "own words with ratify and no type are refused, filed, and the refusal names propose", %{tmp_dir: dir} do
    {0, out, _} = run_one(dir, [{:user, "2026-12-07 09:26", "\"A widget MAY wait.\" ratify"}])
    assert out =~ "propose"
    assert proposal(dir, "2026-12-07", "t1") =~ "type: none"
  end

  test "found in links a statement to a line of another file, at its commit", %{tmp_dir: dir} do
    repo(dir)
    put(dir, "old/2026-11-20_old-thread.md", "# an old transcript, no checksum\n\nline 3\nyes, do that\n")
    put(dir, @t1, transcript([{:claude, "[1] rule, found in 2026-11-20_old-thread#L4: One MAY be."}, {:user, "2026-12-07 09:26", "ratify 1"}]))
    sha = commit(dir)
    {0, _} = ratified(dir, [@t1])
    assert statement(dir, "1") =~ "found_in: [https://github.com/owner/rec/blob/#{sha}/old/2026-11-20_old-thread.md?plain=1#L4]\n"
    commit(dir)
    assert {0, _} = ratified(dir, ["--check"])
  end

  test "found in a line the file does not have, or a file not there, refuses the ratification", %{tmp_dir: dir} do
    repo(dir)
    put(dir, "old/2026-11-20_old-thread.md", "one\ntwo\n")

    put(dir, @t1, transcript([
      {:claude, "[1] rule, found in 2026-11-20_old-thread#L3: One MAY be.\n[2] rule, found in 2026-11-21_nowhere#L1: Two MAY be."},
      {:user, "2026-12-07 09:26", "ratify 1, 2"}
    ]))

    commit(dir)
    {0, out} = ratified(dir, [@t1])
    refute statement?(dir, "1")
    refute statement?(dir, "2")
    assert out =~ "has no line 3"
    assert out =~ "no committed file 2026-11-21_nowhere.md"
    assert proposal(dir, "2026-12-07", "1") =~ "found_in: [2026-11-20_old-thread#L3]"
  end

  test "found in a quoted fragment links the one earlier line of the same thread that holds it", %{tmp_dir: dir} do
    {0, _, sha} =
      run_one(dir, [
        {:claude, "Five recommendations: one, ids from the source."},
        {:user, "2026-12-07 09:26", "go with your recommendations on all five"},
        {:claude, "You said go with your recommendations on all five, so:\n[1] rule, found in \"go with your recommendations\": Ids come from the source."},
        {:user, "09:30", "ratify 1"}
      ])

    assert statement(dir, "1") =~ "found_in: [https://github.com/owner/rec/blob/#{sha}/#{@t1}?plain=1#L15]\n"
  end

  test "a fragment no earlier line holds, or that several do, refuses the ratification", %{tmp_dir: dir} do
    {0, out, _} =
      run_one(dir, [
        {:user, "2026-12-07 09:26", "yes\nyes, and more"},
        {:claude, "[1] rule, found in \"yes\": One MAY be.\n[2] rule, found in “never said”: Two MAY be."},
        {:user, "09:30", "ratify 1, 2"}
      ])

    refute statement?(dir, "1")
    refute statement?(dir, "2")
    assert out =~ "2 lines before its turn hold it"
    assert out =~ "no line before its turn holds it"
    assert proposal(dir, "2026-12-07", "2") =~ "found_in: [“never said”]"
  end

  test "a clause the header does not know makes the line conversation", %{tmp_dir: dir} do
    {0, out, _} = run_one(dir, [{:claude, "[1] rule, seen in x#L1: One MAY be."}, {:user, "2026-12-07 09:26", "ratify 1"}])
    assert out =~ "never shown"
  end

  defp two_threads(dir, second) do
    repo(dir)
    put(dir, @t1, transcript([{:claude, "[2] rule: One MAY be."}, {:user, "2026-12-07 09:26", "later"}]))
    commit(dir)
    {0, _} = ratified(dir, [@t1])
    commit(dir)
    put(dir, @t2, transcript(second))
    commit(dir)
  end

  test "a sentence that reshows a proposal takes its place, and the statement says so", %{tmp_dir: dir} do
    two_threads(dir, [{:claude, "[1] rule, reshows #{@stem}#2: One MAY be, again."}, {:user, "2026-12-08 09:00", "ratify 1"}])
    assert proposal?(dir, "2026-12-07", "2")
    {0, out} = ratified(dir, [@t2])
    refute proposal?(dir, "2026-12-07", "2")
    assert out =~ "shown again, as #{@stem2}#1"
    assert File.read!(Path.join(dir, "record/#{@stem2}/1.md")) =~ "reshows: [#{@stem}#2]\n"
    commit(dir)
    assert {0, _} = ratified(dir, ["--check"])
  end

  test "a run prints the refusals of the transcripts it was given, not of the others it reads", %{tmp_dir: dir} do
    repo(dir)
    put(dir, @t1, transcript([{:claude, "[2] rule: One MAY be."}, {:user, "2026-12-07 09:26", "\"x\" ratify"}]))
    commit(dir)
    {0, out1} = ratified(dir, [@t1])
    assert out1 =~ "refused"
    commit(dir)
    put(dir, @t2, transcript([{:claude, "[1] rule: Two MAY be."}, {:user, "2026-12-08 09:00", "ratify 1"}]))
    commit(dir)
    {0, out2} = ratified(dir, [@t2])
    refute out2 =~ "refused"
    commit(dir)
    {0, out3} = ratified(dir, ["--check"])
    assert out3 =~ "refused"
  end

  test "a reshown proposal left open again is replaced by the newer one", %{tmp_dir: dir} do
    two_threads(dir, [{:claude, "[1] rule, reshows #{@stem}#2: One MAY be, again."}, {:user, "2026-12-08 09:00", "not yet"}])
    {0, _} = ratified(dir, [@t2])
    refute proposal?(dir, "2026-12-07", "2")
    assert File.read!(Path.join(dir, "proposed/2026-12-08/#{@stem2}-1.md")) =~ "reshows: [#{@stem}#2]"
  end

  test "reshows of something that is not an open proposal refuses the ratification", %{tmp_dir: dir} do
    two_threads(dir, [{:claude, "[1] rule, reshows #{@stem}#9: One MAY be."}, {:user, "2026-12-08 09:00", "ratify 1"}])
    {0, out} = ratified(dir, [@t2])
    assert out =~ "not a proposal open in an earlier thread"
    assert proposal?(dir, "2026-12-07", "2")
  end

  test "the reshown thread is read even when no file names it, so the record depends on the transcripts alone", %{tmp_dir: dir} do
    repo(dir)
    put(dir, @t1, transcript([{:claude, "[2] rule: One MAY be."}, {:user, "2026-12-07 09:26", "later"}]))
    put(dir, @t2, transcript([{:claude, "[1] rule, reshows #{@stem}#2: One MAY be."}, {:user, "2026-12-08 09:00", "ratify 1"}]))
    commit(dir)
    {0, _} = ratified(dir, [@t2])
    assert File.exists?(Path.join(dir, "record/#{@stem2}/1.md"))
    refute proposal?(dir, "2026-12-07", "2")
  end

  test "a proposal whose exact words a later thread ratified is taken out", %{tmp_dir: dir} do
    two_threads(dir, [{:claude, "[1] rule: One MAY be."}, {:user, "2026-12-08 09:00", "ratify 1"}])
    {0, out} = ratified(dir, [@t2])
    refute proposal?(dir, "2026-12-07", "2")
    assert out =~ "already in the record, as #{@stem2}#1"
  end

  test "a proposal with other words, or another type, stays", %{tmp_dir: dir} do
    two_threads(dir, [{:claude, "[1] rule: One MAY be!\n[3] definition of *one*: One MAY be."}, {:user, "2026-12-08 09:00", "ratify 1, 3"}])
    {0, _} = ratified(dir, [@t2])
    assert File.exists?(Path.join(dir, "record/#{@stem2}/3.md"))
    assert proposal?(dir, "2026-12-07", "2")
  end

  ## The checks (D7)

  test "run twice, the same files, and --check passes", %{tmp_dir: dir} do
    {0, _, _} = run_one(dir, [{:claude, "#{@def1}\n#{@rule2}"}, {:user, "2026-12-07 09:26", "ratify 1, 2"}])
    before = for f <- Path.wildcard(Path.join(dir, "record/**/*.md")), into: %{}, do: {f, File.read!(f)}
    {0, _} = socrates(dir, ["ratified", "--record", "record", "--proposed", "proposed", @t1])
    after_ = for f <- Path.wildcard(Path.join(dir, "record/**/*.md")), into: %{}, do: {f, File.read!(f)}
    assert before == after_
    commit(dir)
    assert {0, _} = socrates(dir, ["ratified", "--record", "record", "--proposed", "proposed", "--check"])
  end

  test "a statement edited by hand fails the check, and nothing is written", %{tmp_dir: dir} do
    {0, _, _} = run_one(dir, [{:claude, "#{@def1}\n#{@rule2}"}, {:user, "2026-12-07 09:26", "ratify 1"}])
    path = Path.join([dir, "record", @stem, "1.md"])
    File.write!(path, String.replace(File.read!(path), "names it", "names them"))
    assert {1, out} = socrates(dir, ["ratified", "--record", "record", "--proposed", "proposed", "--check"])
    assert out =~ "#{@stem}#1"
    assert {1, _} = socrates(dir, ["ratified", "--record", "record", "--proposed", "proposed"])
  end

  test "a statement file with no ratification behind it fails the check", %{tmp_dir: dir} do
    {0, _, _} = run_one(dir, [{:claude, @def1}, {:user, "2026-12-07 09:26", "ratify 1"}])
    put(dir, "record/#{@stem}/7.md", String.replace(statement(dir, "1"), "#{@stem}#1", "#{@stem}#7"))
    assert {1, out} = socrates(dir, ["ratified", "--record", "record", "--proposed", "proposed", "--check"])
    assert out =~ "#{@stem}#7"
  end

  test "a transcript whose turns were edited is refused whole", %{tmp_dir: dir} do
    repo(dir)
    content = transcript([{:claude, @def1}, {:user, "2026-12-07 09:26", "ratify 1"}])
    put(dir, @t1, String.replace(content, "names it", "names them"))
    commit(dir)
    assert {1, out} = socrates(dir, ["ratified", "--record", "record", "--proposed", "proposed", @t1])
    assert out =~ "checksum"
    refute File.exists?(Path.join(dir, "record"))
  end

  test "a transcript with no checksum is not read", %{tmp_dir: dir} do
    repo(dir)
    put(dir, @t1, transcript([{:claude, @def1}, {:user, "2026-12-07 09:26", "ratify 1"}], checksum: false))
    commit(dir)
    assert {1, out} = socrates(dir, ["ratified", "--record", "record", "--proposed", "proposed", @t1])
    assert out =~ "checksum"
  end

  test "a transcript not committed is refused", %{tmp_dir: dir} do
    repo(dir)
    put(dir, "README.md", "x")
    commit(dir)
    put(dir, @t1, transcript([{:claude, @def1}, {:user, "2026-12-07 09:26", "ratify 1"}]))
    assert {2, out} = socrates(dir, ["ratified", "--record", "record", "--proposed", "proposed", @t1])
    assert out =~ "commit"
  end

  test "a transcript changed since its last commit is refused", %{tmp_dir: dir} do
    repo(dir)
    put(dir, @t1, transcript([{:claude, @def1}, {:user, "2026-12-07 09:26", "ratify 1"}]))
    commit(dir)
    File.write!(Path.join(dir, @t1), String.replace(File.read!(Path.join(dir, @t1)), "# T:", "# U:"))
    assert {2, out} = socrates(dir, ["ratified", "--record", "record", "--proposed", "proposed", @t1])
    assert out =~ "commit"
  end

  test "a link pinned to a commit that does not hold the line fails the check", %{tmp_dir: dir} do
    repo(dir)
    put(dir, @t1, transcript([{:claude, "Nothing yet."}, {:user, "2026-12-07 09:20", "hello"}, {:claude, "[1] rule: One MAY be."}]))
    old = commit(dir)

    put(dir, @t1, transcript([{:claude, "Nothing yet."}, {:user, "2026-12-07 09:20", "hello"}, {:claude, "[1] rule: One MAY be."}, {:user, "09:30", "ratify 1"}]))
    commit(dir)
    {0, _} = socrates(dir, ["ratified", "--record", "record", "--proposed", "proposed", @t1])
    assert {0, _} = socrates(dir, ["ratified", "--record", "record", "--proposed", "proposed", "--check"])

    path = Path.join([dir, "record", @stem, "1.md"])
    File.write!(path, Regex.replace(~r{/blob/[0-9a-f]+/}, File.read!(path), "/blob/#{old}/"))
    assert {1, out} = socrates(dir, ["ratified", "--record", "record", "--proposed", "proposed", "--check"])
    assert out =~ "pinned commit"
  end

  test "a shallow clone gives the same record", %{tmp_dir: dir} do
    src = Path.join(dir, "src")
    File.mkdir_p!(src)
    {0, _, _} = run_one(src, [{:claude, "#{@def1}\n#{@rule2}"}, {:user, "2026-12-07 09:26", "ratify 1, 2"}])
    commit(src)
    put(src, "more.md", "a later commit")
    commit(src)
    git(dir, ["clone", "-q", "--depth", "1", "file://" <> src, "shallow"])
    git(Path.join(dir, "shallow"), ["remote", "set-url", "origin", "https://github.com/owner/rec.git"])
    assert git(Path.join(dir, "shallow"), ["rev-parse", "--is-shallow-repository"]) == "true\n"
    assert {0, _} = socrates(Path.join(dir, "shallow"), ["ratified", "--record", "record", "--proposed", "proposed", "--check"])
  end
end
