defmodule Socrates.AuthoredTest do
  use ExUnit.Case, async: false

  import ExUnit.CaptureIO

  alias Socrates.{Authored, Record, RecordCLI}

  @moduletag :tmp_dir

  @morning """
  scheme: journal/1

  ## did — What did I do?

  [did_1] read the *stratta* plan

  ## observed — What did I find to be true?

  [def_1] *stratta* : the product being built

  ## challenged — What pushes against something I hold?

  none

  ## concluded — What do I conclude?

  [infer_1](did_1) the *stratta* plan needs a thin chain first

  ## decided — What do I decide?

  [act_1](infer_1) *stratta* verification goes first
    done: one change has gone through every link

  ## direction — Does any decision change direction.md?

  act_1: stratta

  ## carry — What became of each open decision?

  ## notes — Anything else, in prose.

  Free text.
  """

  defp evening(carry) do
    """
    scheme: journal/1

    ## did — What did I do?

    [did_1] drafted the *stratta* done states

    ## observed — What did I find to be true?

    none

    ## challenged — What pushes against something I hold?

    [attest_1](against claim:2026-12-03-b-morning-infer-1) a thin chain may miss the demo

    ## concluded — What do I conclude?

    none

    ## decided — What do I decide?

    [act_1](did_1) the *stratta* gate runs on the Mac first
      done: the gate passes on the Mac

    ## direction — Does any decision change direction.md?

    none

    ## carry — What became of each open decision?

    #{carry}

    ## notes — Anything else, in prose.
    """
  end

  defp git(dir, args), do: System.cmd("git", ["-C", dir | args], stderr_to_stdout: true)

  defp record(dir) do
    File.write!(Path.join(dir, "socrates.json"), ~s({"name":"rec","operator":"mark","dag":"dag","authored":["j"]}))
    File.mkdir_p!(Path.join(dir, "j"))
    git(dir, ["init", "-q"])
    git(dir, ["config", "user.email", "t@example.com"])
    git(dir, ["config", "user.name", "t"])
    dir
  end

  defp write(dir, name, text), do: File.write!(Path.join([dir, "j", name]), text)

  defp commit(dir, msg) do
    git(dir, ["add", "-A"])
    git(dir, ["commit", "-q", "-m", msg])
  end

  defp codes(dir, name) do
    {_f, findings} = Record.check(Record.load(dir), Path.join([dir, "j", name]))
    Enum.map(findings, &elem(&1, 1))
  end

  defp cli(args) do
    {code, out} = with_io(:stderr, fn -> RecordCLI.run(hd(args), tl(args)) end)
    {code, out}
  end

  describe "parse" do
    test "reads statements, fields, relations, direction and carry" do
      p = Authored.parse(@morning)
      assert p.scheme_id == "journal/1"
      assert Enum.map(p.statements, & &1.id) == ~w(did_1 def_1 infer_1 act_1)
      act = Enum.find(p.statements, &(&1.id == "act_1"))
      assert act.fields == %{"done" => "one change has gone through every link"}
      assert Authored.terms(act) == ["stratta"]
      assert act.rels == [{"depends", "infer_1"}]
      assert [{"act_1", "stratta", _}] = p.direction
      d = Enum.find(p.statements, &(&1.id == "def_1"))
      assert {d.term, d.def_body} == {"stratta", "the product being built"}
      assert p.findings == []
    end

    test "names its relations" do
      p = Authored.parse("scheme: journal/1\n\n## challenged — x\n\n[attest_1](against claim:a, replaces claim:b, supports claim:c) x\n")
      assert hd(p.statements).rels == [{"against", "claim:a"}, {"replaces", "claim:b"}, {"supports", "claim:c"}]
    end

    test "file-based claim ids" do
      assert Authored.claim_id("2026-12-03-morning", "act_1") == "claim:2026-12-03-morning-act-1"
    end
  end

  describe "the gate" do
    test "a good entry passes", %{tmp_dir: dir} do
      record(dir)
      write(dir, "2026-12-03-a.md", @morning)
      assert codes(dir, "2026-12-03-a.md") == []
    end

    test "refuses a decision without a done state, reasons or a term", %{tmp_dir: dir} do
      record(dir)
      text = String.replace(@morning, "[act_1](infer_1) *stratta* verification goes first\n  done: one change has gone through every link", "[act_1] verification goes first")
      write(dir, "2026-12-03-a.md", text)
      c = codes(dir, "2026-12-03-a.md")
      assert "E_NO_DONE" in c and "E_ACT_NO_DEPS" in c and "E_NO_TERM" in c
    end

    test "refuses a challenge with no 'against', an undefined term, and sections out of order", %{tmp_dir: dir} do
      record(dir)
      text =
        @morning
        |> String.replace("## challenged — What pushes against something I hold?\n\nnone", "## challenged — What pushes against something I hold?\n\n[attest_1] it may not work")
        |> String.replace("*stratta* verification goes first", "*nowhere* verification goes first")

      write(dir, "2026-12-03-a.md", text)
      c = codes(dir, "2026-12-03-a.md")
      assert "E_NO_AGAINST" in c and "E_TERM_UNDEF" in c

      swapped = String.replace(@morning, "## did — What did I do?\n\n[did_1] read the *stratta* plan\n\n", "") <> "\n## did — What did I do?\n\nnone\n"
      write(dir, "2026-12-03-a.md", swapped)
      assert "E_SECTION" in codes(dir, "2026-12-03-a.md")
    end

    test "a later file accounts for every open decision", %{tmp_dir: dir} do
      record(dir)
      write(dir, "2026-12-03-b-morning.md", @morning)
      commit(dir, "morning")
      write(dir, "2026-12-03-a-evening.md", evening(""))
      assert "E_CARRY" in codes(dir, "2026-12-03-a-evening.md")
      write(dir, "2026-12-03-a-evening.md", evening("claim:2026-12-03-b-morning-act-1 open"))
      refute "E_CARRY" in codes(dir, "2026-12-03-a-evening.md")
    end

    test "'on:' is refused: a statement is about the terms it uses", %{tmp_dir: dir} do
      record(dir)
      write(dir, "2026-12-03-a.md", String.replace(@morning, "  done: one change", "  on: stratta\n  done: one change"))
      {_f, findings} = Record.check(Record.load(dir), Path.join([dir, "j", "2026-12-03-a.md"]))
      assert [{:error, "E_FIELD", "act_1", d}] = findings
      assert d =~ "'on' is gone"
    end

    test "files of one day go in the order git added them, not by name", %{tmp_dir: dir} do
      record(dir)
      # "b-morning" sorts after "a-evening" by name but was committed first.
      write(dir, "2026-12-03-b-morning.md", @morning)
      commit(dir, "morning")
      write(dir, "2026-12-03-a-evening.md", evening("claim:2026-12-03-b-morning-act-1 open"))
      commit(dir, "evening")
      r = Record.load(dir)
      assert Enum.map(r.files, & &1.stem) == ~w(2026-12-03-b-morning 2026-12-03-a-evening)
      assert codes(dir, "2026-12-03-a-evening.md") == []
    end

    test "warns on an unlinked decision only when a term it uses is narrow (D7)", %{tmp_dir: dir} do
      record(dir)
      narrow =
        String.replace(@morning, "[def_1] *stratta* : the product being built",
          "[def_1] *stratta* : the product being built\n[def_2](refines def:stratta) *stratta verification* : checking stratta's changes")
        |> String.replace("*stratta* verification goes first", "*stratta verification* goes first")

      write(dir, "2026-12-03-b-morning.md", narrow)
      commit(dir, "morning")
      # the warning reads decisions in the dag, so the morning is exported first
      assert {0, _} = cli(["export", "--record", dir, Path.join([dir, "j", "2026-12-03-b-morning.md"])])
      commit(dir, "nodes")
      ev = evening("claim:2026-12-03-b-morning-act-1 open") |> String.replace("the *stratta* gate", "the *stratta verification* gate")
      write(dir, "2026-12-03-a-evening.md", ev)
      assert codes(dir, "2026-12-03-a-evening.md") == ["W_UNLINKED"]

      linked = String.replace(ev, "[act_1](did_1)", "[act_1](did_1, refines claim:2026-12-03-b-morning-act-1)")
      write(dir, "2026-12-03-a-evening.md", linked)
      assert codes(dir, "2026-12-03-a-evening.md") == []
    end
  end

  describe "export" do
    test "needs a commit, writes ratified nodes once, then freezes the file", %{tmp_dir: dir} do
      record(dir)
      path = Path.join([dir, "j", "2026-12-03-a.md"])
      write(dir, "2026-12-03-a.md", @morning)

      assert {1, out} = cli(["export", "--record", dir, path])
      assert out =~ "commit the file first"

      commit(dir, "entry")
      assert {0, _} = cli(["export", "--record", dir, path])

      act = File.read!(Path.join(dir, "dag/claims/2026-12-03/2026-12-03-a-act-1.md"))
      assert act =~ "id: claim:2026-12-03-a-act-1"
      assert act =~ "depends_on: [claim:2026-12-03-a-infer-1]"
      assert act =~ "ratified: mark"
      assert act =~ "uses: [def:stratta]"
      assert act =~ ~s(title: "stratta verification goes first")
      refute act =~ "subject:"
      assert File.exists?(Path.join(dir, "dag/definitions/stratta.md"))

      commit(dir, "nodes")
      assert {0, out} = cli(["export", "--record", dir, path])
      assert out =~ "exported already"
      assert codes(dir, "2026-12-03-a.md") == []

      write(dir, "2026-12-03-a.md", String.replace(@morning, "verification goes first", "verification goes last"))
      assert "E_FROZEN" in codes(dir, "2026-12-03-a.md")
    end
  end

  @proposals """
  scheme: proposals/1

  ## proposed — What does the agent propose?

  [infer_1](claim:2026-12-03-a-act-1) the *stratta* chain needs a done state per link
    said_by: claude

  [act_1](infer_1) agree each *stratta* link's done state before starting
    done: a list of links, each with its done state
    said_by: claude

  [attest_1](claim:2026-12-03-a-infer-1) the demo date is fixed
    said_by: claude

  ## notes — Anything else, in prose.
  """

  describe "rulings" do
    setup %{tmp_dir: dir} do
      record(dir)
      File.write!(Path.join(dir, "socrates.json"), ~s({"name":"rec","operator":"mark","dag":"dag","authored":["j"],"rulings":"j/{yyyy}/rulings"}))
      write(dir, "2026-12-03-a.md", @morning)
      write(dir, "2026-12-04-thread.md", @proposals)
      commit(dir, "files")
      for f <- ~w(2026-12-03-a.md 2026-12-04-thread.md), do: {0, _} = cli(["export", "--record", dir, Path.join([dir, "j", f])])
      commit(dir, "nodes")
      :ok
    end

    test "export with no files writes every committed file not yet written", %{tmp_dir: dir} do
      write(dir, "2026-12-05-b.md", String.replace(@proposals, "claim:2026-12-03-a-act-1", "claim:2026-12-04-thread-act-1"))
      write(dir, "2026-12-05-c.md", @proposals)
      commit(dir, "b and c")
      File.write!(Path.join([dir, "j", "2026-12-05-d.md"]), @proposals)
      assert {0, _} = cli(["export", "--record", dir])
      assert File.exists?(Path.join(dir, "dag/claims/2026-12-05/2026-12-05-b-act-1.md"))
      assert File.exists?(Path.join(dir, "dag/claims/2026-12-05/2026-12-05-c-act-1.md"))
      refute File.exists?(Path.join(dir, "dag/claims/2026-12-05/2026-12-05-d-act-1.md"))
      commit(dir, "nodes")
      File.rm!(Path.join([dir, "j", "2026-12-05-d.md"]))
      assert {0, out} = cli(["export", "--record", dir])
      assert out =~ "nothing to export"
    end

    test "proposals are written unratified, with their done state", %{tmp_dir: dir} do
      act = File.read!(Path.join(dir, "dag/claims/2026-12-04/2026-12-04-thread-act-1.md"))
      refute act =~ "ratified:"
      assert act =~ "said_by: claude"
      assert act =~ ~s(done: "a list of links, each with its done state")
    end

    test "accept and reject write the ruling once", %{tmp_dir: dir} do
      assert {0, _} = cli(["accept", "--record", dir, "--date", "2026-12-04", "claim:2026-12-04-thread-infer-1"])
      assert File.read!(Path.join(dir, "dag/claims/2026-12-04/2026-12-04-thread-infer-1.md")) =~ "ratified: mark, 2026-12-04\n---"
      assert {1, out} = cli(["accept", "--record", dir, "claim:2026-12-04-thread-infer-1"])
      assert out =~ "ratified already"
      assert {0, _} = cli(["reject", "--record", dir, "--date", "2026-12-04", "claim:2026-12-04-thread-attest-1"])
      assert File.read!(Path.join(dir, "dag/claims/2026-12-04/2026-12-04-thread-attest-1.md")) =~ "rejected: mark, 2026-12-04"
      assert {1, _} = cli(["accept", "--record", dir, "claim:nope"])
    end

    test "rule applies rulings from the viewer and writes revisions in a rulings file", %{tmp_dir: dir} do
      rulings = %{
        "rulings" => %{
          "claim:2026-12-04-thread-infer-1" => %{"ruling" => "accepted", "at" => "2026-12-04T10:00:00Z"},
          "claim:2026-12-04-thread-attest-1" => %{"ruling" => "rejected", "at" => "2026-12-04T10:01:00Z"},
          "claim:2026-12-04-thread-act-1" => %{
            "ruling" => "revised",
            "at" => "2026-12-04T10:02:00Z",
            "revision" =>
              "[act_1](claim:2026-12-04-thread-infer-1, replaces claim:2026-12-04-thread-act-1) agree the done states with Claude before the first *stratta* change\n  done: the done states are in stratta's next.md"
          }
        }
      }

      json = Path.join(dir, "rulings.json")
      File.write!(json, JSON.encode!(rulings))
      assert {0, out} = cli(["rule", "--record", dir, json])
      [rel] = Regex.run(~r/j\/\d{4}\/rulings\/[\d-]+-rulings\.md/, out)
      text = File.read!(Path.join(dir, rel))
      assert text =~ "scheme: rulings/1"
      assert text =~ "[act_1](claim:2026-12-04-thread-infer-1, replaces claim:2026-12-04-thread-act-1) agree the done states"

      commit(dir, "rulings")
      assert {0, _} = cli(["export", "--record", dir, Path.join(dir, rel)])
      stem = Path.basename(rel, ".md")
      node = File.read!(Path.join([dir, "dag/claims", String.slice(stem, 0, 10), stem <> "-act-1.md"]))
      assert node =~ "supersedes: [claim:2026-12-04-thread-act-1]"
      assert node =~ "ratified: mark"
    end

    test "revisions go only to a folder the record reads", %{tmp_dir: dir} do
      File.write!(Path.join(dir, "socrates.json"), ~s({"name":"rec","operator":"mark","dag":"dag","authored":["j"],"rulings":"elsewhere"}))
      json = Path.join(dir, "rulings.json")
      File.write!(json, JSON.encode!(%{"rulings" => %{"claim:2026-12-04-thread-act-1" => %{"ruling" => "revised", "revision" => "[act_1](replaces claim:2026-12-04-thread-act-1, claim:2026-12-04-thread-infer-1) *stratta* x y\n  done: z"}}}))
      assert {1, out} = cli(["rule", "--record", dir, json])
      assert out =~ "not under 'authored'"
      refute File.exists?(Path.join(dir, "elsewhere"))
    end

    test "a revision that does not replace its proposal is not written", %{tmp_dir: dir} do
      json = Path.join(dir, "rulings.json")
      File.write!(json, JSON.encode!(%{"rulings" => %{"claim:2026-12-04-thread-act-1" => %{"ruling" => "revised", "revision" => "[act_1](claim:2026-12-04-thread-infer-1) *stratta* something else\n  done: x"}}}))
      assert {1, out} = cli(["rule", "--record", dir, json])
      assert out =~ "does not replace it"
      refute File.exists?(Path.join(dir, "j/2026/rulings"))
    end
  end
end
