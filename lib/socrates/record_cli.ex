defmodule Socrates.RecordCLI do
  @moduledoc """
  The commands over a record (plan 0007): authored files checked by the gate
  and written into the record's `dag/` as artifact-dag nodes.

      socrates check   [--record DIR] <file>...   the gate; exit 1 on any error
      socrates export  [--record DIR] [<file>...] the gate, then the nodes written;
                                                  no files: every committed file not yet written
      socrates new     [--record DIR] [--scheme S] [--date D]   a blank file
      socrates related [--record DIR] [--days N] <file>   decisions beside its decisions
      socrates metrics [--record DIR]             numbers across the authored files
      socrates accept  [--record DIR] [--date D] <id>...   ratify proposed nodes as written
      socrates reject  [--record DIR] [--date D] <id>...   mark proposed nodes rejected
      socrates rule    [--record DIR] <rulings.json>       apply rulings copied from the viewer

  A ruling is accept, reject or revise (plan 0007, D8). `rule` writes each
  revision, the operator's own words in the notation, into a `rulings/1` file
  (path from `rulings` in socrates.json); it is committed and exported like
  any authored file, and its `replaces` link closes the proposal.

  `--record` defaults to the current directory. Findings go to stderr,
  artifacts to stdout (D6).
  """

  alias Socrates.{Authored, Record, Scheme}

  @switches [record: :string, scheme: :string, date: :string, days: :integer]

  def run(cmd, argv) do
    {opts, args, bad} = OptionParser.parse(argv, strict: @switches)

    cond do
      bad != [] ->
        err("unknown option: #{bad |> hd() |> elem(0)}")
        2

      not File.dir?(Keyword.get(opts, :record, ".")) ->
        err("no record at #{Keyword.get(opts, :record)}")
        2

      true ->
        r = Record.load(Keyword.get(opts, :record, "."))
        command(cmd, r, args, opts)
    end
  end

  defp command("check", _r, [], _), do: usage("socrates check [--record DIR] <file>...")
  defp command("export", r, [], _) do
    pending =
      for f <- r.files,
          Record.written(r, f) == %{},
          git(r, ["ls-files", "--", f.rel]) != "",
          git(r, ["status", "--porcelain", "--", f.rel]) == "",
          do: f.path

    if pending == [] do
      err("nothing to export: every committed authored file is written")
      0
    else
      command("export", r, pending, [])
    end
  end
  defp command("related", _r, [], _), do: usage("socrates related [--record DIR] [--days N] <file>")

  defp command("check", r, files, _) do
    with :ok <- exist(files) do
      results = Enum.map(files, &report(r, &1))
      if Enum.all?(results), do: 0, else: 1
    end
  end

  defp command("export", r, files, _) do
    with :ok <- exist(files) do
      Enum.reduce(files, 0, fn path, code ->
        r = Record.load(r.root)
        max(code, export(r, path))
      end)
    end
  end

  defp command("new", r, _, opts) do
    scheme_id = Keyword.get(opts, :scheme, "journal/1")
    date = Keyword.get(opts, :date, Date.utc_today() |> Date.to_iso8601())

    case Scheme.get(scheme_id) do
      nil ->
        err("no scheme '#{scheme_id}'; there are #{Enum.join(Map.keys(Scheme.all()), ", ")}")
        2

      scheme ->
        IO.puts("scheme: #{scheme_id}\n")

        Enum.each(scheme["sections"], fn sec ->
          IO.puts("## #{sec["id"]} — #{sec["question"]}\n")

          if sec["answer"] == "carry" do
            titles = titles(r)

            for id <- Record.open_acts(r, {date, Record.uncommitted() + 1, "~"}) do
              IO.puts("#{id} open    <!-- #{titles[id]} -->")
            end

            IO.puts("")
          end
        end)

        0
    end
  end

  defp command("related", r, [path | _], opts) do
    with :ok <- exist([path]) do
      days = Keyword.get(opts, :days, 7)
      f = Record.file(r, path)
      d0 = Date.from_iso8601!(f.date || Date.to_iso8601(Date.utc_today()))

      for s <- f.parsed.statements, s.type == "act", term <- Authored.terms(s) do
        IO.puts("#{s.id} (*#{term}*): #{s.body}")

        Record.decisions_on(r, Authored.term_id(term))
        |> Enum.map(fn {id, n} -> {id, n, age(d0, n["made"])} end)
        |> Enum.filter(fn {_, _, a} -> a != nil and a >= 0 and a <= days end)
        |> Enum.sort_by(fn {_, n, _} -> n["made"] end, :desc)
        |> Enum.each(fn {id, n, _} -> IO.puts("  #{id}  #{n["made"]}  #{n["title"]}") end)
      end

      0
    end
  end

  defp command("metrics", r, _, _), do: metrics(r)

  defp command(cmd, _r, [], _) when cmd in ~w(accept reject rule), do: usage("socrates #{cmd} [--record DIR] " <> if(cmd == "rule", do: "<rulings.json>", else: "[--date D] <id>..."))

  defp command(cmd, r, ids, opts) when cmd in ~w(accept reject) do
    date = Keyword.get(opts, :date, Date.to_iso8601(Date.utc_today()))
    ruling = if cmd == "accept", do: "accepted", else: "rejected"
    results = for id <- ids, do: apply_ruling(r, id, ruling, date)
    if Enum.all?(results, &(&1 == :ok)), do: 0, else: 1
  end

  defp command("rule", r, [path | _], _) do
    with :ok <- exist([path]),
         {:ok, %{"rulings" => rulings}} when is_map(rulings) <- JSON.decode(File.read!(path)) do
      {revisions, plain} = Enum.split_with(rulings, fn {_, v} -> v["ruling"] == "revised" end)

      plain_results =
        for {id, v} <- Enum.sort(plain) do
          apply_ruling(r, id, v["ruling"], String.slice(v["at"] || Date.to_iso8601(Date.utc_today()), 0, 10))
        end

      rev_result = if revisions == [], do: :ok, else: write_revisions(r, Enum.sort(revisions))
      if Enum.all?([rev_result | plain_results], &(&1 == :ok)), do: 0, else: 1
    else
      {:ok, _} ->
        err("#{path}: not rulings: expected {\"rulings\": {<id>: {\"ruling\": ...}}}")
        2

      {:error, e} ->
        err("#{path}: not JSON: #{inspect(e)}")
        2

      code ->
        code
    end
  end

  ## rulings

  defp apply_ruling(r, id, ruling, date) do
    node = r.nodes[id]

    cond do
      ruling not in ~w(accepted rejected) ->
        err("#{id}: '#{ruling}' is not a ruling; accepted, rejected or revised")
        :error

      node == nil ->
        err("#{id}: no such node in #{r.dag}/")
        :error

      node["ratified"] not in [nil, ""] ->
        err("#{id}: ratified already (#{node["ratified"]}); nothing written")
        :error

      node["rejected"] not in [nil, ""] ->
        err("#{id}: rejected already (#{node["rejected"]}); nothing written")
        :error

      not Regex.match?(~r/^\d{4}-\d{2}-\d{2}$/, date) ->
        err("#{id}: '#{date}' is not a date, YYYY-MM-DD")
        :error

      true ->
        field = if ruling == "accepted", do: "ratified", else: "rejected"
        p = node["path"]
        text = File.read!(p)
        [_, fm, rest] = Regex.run(~r/\A---\n(.*?)\n---\n(.*)\z/s, text)
        File.write!(p, "---\n" <> fm <> "\n#{field}: #{r.operator}, #{date}\n---\n" <> rest)
        IO.puts(Path.relative_to(p, r.root))
        err("#{id}: #{ruling}")
        :ok
    end
  end

  # Each revision is the operator's own text in the notation. Their local ids
  # are renumbered so that several revisions share one file.
  defp write_revisions(r, revisions) do
    do_write_revisions(r, revisions)
  catch
    :outside -> :error
  end

  defp do_write_revisions(r, revisions) do
    date = Date.to_iso8601(Date.utc_today())
    {blocks, _} =
      Enum.map_reduce(revisions, %{}, fn {id, v}, used ->
        renumber(id, v["revision"] || "", used)
      end)

    case Enum.filter(blocks, &match?({:error, _}, &1)) do
      [] ->
        dir = Path.join(r.root, Record.rulings_dir(r, date))
        rel_dir = Path.relative_to(dir, r.root)

        unless Enum.any?(r.authored, &(&1 == "." or rel_dir == &1 or String.starts_with?(rel_dir, String.trim_trailing(&1, "/") <> "/"))) do
          err("#{rel_dir}: not under 'authored' in socrates.json (#{Enum.join(r.authored, ", ")}); set 'rulings' to a folder there")
          throw(:outside)
        end

        path = free_path(dir, date <> "-rulings")
        File.mkdir_p!(dir)
        body = Enum.map_join(blocks, "\n", fn {:ok, text} -> text end)
        File.write!(path, "scheme: rulings/1\n\n## revised — What do I write in place of a proposal?\n\n" <> body)
        r = Record.load(r.root)
        {f, findings} = Record.check(r, path)

        if Enum.any?(findings, &(elem(&1, 0) == :error)) do
          report(r, path)
          File.rm!(path)
          err("#{f.rel}: not written; correct the revisions and rule again")
          :error
        else
          IO.puts(f.rel)
          err("#{f.rel}: #{length(revisions)} revision(s) written; commit it, then: socrates export #{f.rel}")
          :ok
        end

      bad ->
        for {:error, msg} <- bad, do: err(msg)
        :error
    end
  end

  defp renumber(id, text, used) do
    p = Authored.parse("scheme: rulings/1\n\n## revised — x\n\n" <> text)

    cond do
      p.findings != [] ->
        {{:error, "#{id}: the revision is not in the notation: " <> Enum.map_join(p.findings, "; ", fn {_, c, w, d} -> "#{c} #{w}: #{d}" end)}, used}

      p.statements == [] ->
        {{:error, "#{id}: the revision is empty"}, used}

      not Enum.any?(p.statements, fn s -> {"replaces", id} in s.rels end) ->
        {{:error, "#{id}: the revision does not replace it: add 'replaces #{id}' to a statement's ( )"}, used}

      true ->
        {map, used} =
          Enum.map_reduce(p.statements, used, fn s, used ->
            n = Map.get(used, s.type, 0) + 1
            {{s.id, "#{s.type}_#{n}"}, Map.put(used, s.type, n)}
          end)

        map = Map.new(map)

        text =
          Enum.map_join(p.statements, "\n", fn s ->
            rels = Enum.map(s.rels, fn {rel, ref} -> if(rel == "depends", do: "", else: rel <> " ") <> Map.get(map, ref, ref) end)
            head = "[#{map[s.id]}]" <> if(rels == [], do: "", else: "(" <> Enum.join(rels, ", ") <> ")") <> " " <> s.body
            fields = for k <- Authored.fields(s.type, Scheme.get("rulings/1")), v = s.fields[k], do: "  #{k}: #{v}\n"
            head <> "\n" <> Enum.join(fields)
          end)

        {{:ok, text}, used}
    end
  end

  defp free_path(dir, stem, n \\ 1) do
    p = Path.join(dir, stem <> if(n == 1, do: "", else: "-#{n}") <> ".md")
    if File.exists?(p), do: free_path(dir, stem, n + 1), else: p
  end

  ## check

  defp report(r, path) do
    {f, findings} = Record.check(r, path)

    for {level, code, where, detail} <- findings do
      err("#{f.rel}: #{code} #{where}: #{detail}" <> if(level == :warning, do: " (warning)", else: ""))
    end

    errors = Enum.count(findings, &(elem(&1, 0) == :error))
    n = length(f.parsed.statements)
    err("#{f.rel}: gate: #{if errors == 0, do: "pass", else: "refused"} (#{n} statements, #{errors} errors, #{length(findings) - errors} warnings)")
    errors == 0
  end

  ## export

  defp export(r, path) do
    {f, findings} = Record.check(r, path)

    cond do
      Enum.any?(findings, &(elem(&1, 0) == :error)) ->
        report(r, path)
        1

      Record.written(r, f) != %{} ->
        err("#{f.rel}: exported already; nothing written")
        0

      (dirty = git(r, ["status", "--porcelain", "--", f.rel])) != "" or git(r, ["ls-files", "--", f.rel]) == "" ->
        _ = dirty
        err("#{f.rel}: commit the file first: each node names the commit its words are at")
        1

      true ->
        commit = git(r, ["rev-parse", "--short", "HEAD"])
        nodes = nodes(r, f, commit)

        for {rel, text} <- nodes do
          p = Path.join(r.root, rel)
          File.mkdir_p!(Path.dirname(p))
          File.write!(p, text)
        end

        for {rel, _} <- nodes, do: IO.puts(rel)

        err("#{f.rel}: #{length(nodes)} nodes written#{if Scheme.operator?(f.parsed.scheme), do: ", ratified", else: ", proposed"}")
        0
    end
  end

  @kind %{"act" => "decision", "did" => "fact", "infer" => "belief", "ref" => "fact", "attest" => "fact"}

  defp nodes(r, f, commit) do
    p = f.parsed
    operator = Scheme.operator?(p.scheme)
    tag = String.replace(p.scheme_id, "/", "-")

    ids =
      Map.new(p.statements, fn s ->
        {s.id, if(s.type == "def" and s.term, do: "def:" <> Authored.slug(s.term), else: Authored.claim_id(f.stem, s.id))}
      end)

    Enum.map(p.statements, fn s ->
      id = ids[s.id]
      target = fn ref -> Map.get(ids, ref, ref) end

      edges =
        Enum.reduce(s.rels, %{}, fn {rel, ref}, acc ->
          t = target.(ref)

          key =
            cond do
              String.starts_with?(t, "def:") and rel == "depends" -> "uses"
              rel == "depends" -> "depends_on"
              true -> Authored.relations()[rel]
            end

          Map.update(acc, key, [t], &(&1 ++ [t]))
        end)

      # the terms the statement uses are `uses` edges to their defs
      term_defs = for t <- Authored.terms(s), do: Authored.term_id(t)
      edges = if term_defs == [], do: edges, else: Map.update(edges, "uses", term_defs, &Enum.uniq(term_defs ++ &1))

      said_by = if operator, do: r.operator, else: Map.get(s.fields, "said_by", "agent")

      common =
        [
          {"kind", if(s.type == "def", do: nil, else: s.fields["kind"] || @kind[s.type])},
          {"said_by", said_by},
          {"made", f.date},
          {"document", Record.document(r, f)},
          {"section", q(p.headings[s.section] || s.section)},
          {"order", s.line}
        ]

      fm =
        if s.type == "def" do
          [{"id", id}, {"type", "definition"}, {"title", q(s.fields["title"] || s.term)}, {"tags", list([tag])}] ++
            for(k <- ~w(refines uses), edges[k], do: {k, list(edges[k])})
        else
          [
            {"id", id},
            {"type", "claim"},
            {"title", q(title(s))},
            {"subtype", s.type},
            {"tags", list([tag])}
          ] ++
            for(k <- ~w(done by to at evidence), s.fields[k] not in [nil, ""], do: {k, if(k == "by", do: s.fields[k], else: q(s.fields[k]))}) ++ for(k <- ~w(uses depends_on supports contradicts refines supersedes), edges[k], do: {k, list(edges[k])})
        end

      lines =
        (fm ++ common)
        |> Enum.reject(fn {_, v} -> v in [nil, ""] end)
        |> Enum.map(fn {k, v} -> "#{k}: #{v}" end)

      lines =
        lines ++
          ["sources:", "  - \"#{r.name} at #{commit}, line #{s.line}\""] ++
          if(operator, do: ["ratified: #{r.operator}, #{f.date}"], else: [])

      body = if s.type == "def", do: s.def_body, else: s.body

      rel =
        if s.type == "def",
          do: Path.join([r.dag, "definitions", String.trim_leading(id, "def:") <> ".md"]),
          else: Path.join([r.dag, "claims", f.date, String.trim_leading(id, "claim:") <> ".md"])

      {rel, Enum.join(["---" | lines] ++ ["---", body], "\n") <> "\n"}
    end)
  end

  # A title is for viewers: the body without the term marks.
  defp title(s) do
    body = Regex.replace(~r/\*([^*\n]+)\*/, s.body, "\\1")

    cond do
      s.fields["title"] -> s.fields["title"]
      String.length(body) <= 90 -> body
      true -> (body |> String.slice(0, 87) |> String.split(" ") |> Enum.drop(-1) |> Enum.join(" ")) <> " …"
    end
  end

  defp q(s), do: "\"" <> (s |> String.replace("\\", "\\\\") |> String.replace("\"", "\\\"")) <> "\""
  defp list(items), do: "[" <> Enum.join(items, ", ") <> "]"

  ## metrics

  defp metrics(%{files: []}) do
    IO.puts("no authored files yet")
    0
  end

  defp metrics(r) do
    files = r.files
    checked = Enum.map(files, &Record.check(r, &1.path))
    stmts = for f <- files, s <- f.parsed.statements, do: {f, s}
    count = fn t -> Enum.count(stmts, fn {_, s} -> s.type == t end) end
    {first, last} = {hd(files).date, List.last(files).date}

    IO.puts("authored files: #{length(files)} (#{first} to #{last}); by scheme: " <>
              (files |> Enum.frequencies_by(& &1.parsed.scheme_id) |> Enum.map_join(", ", fn {k, v} -> "#{k} #{v}" end)))

    IO.puts("files the gate refuses: #{Enum.count(checked, fn {_, fs} -> Enum.any?(fs, &(elem(&1, 0) == :error)) end)}")
    IO.puts("statements: " <> Enum.map_join(Authored.types(), ", ", &"#{&1} #{count.(&1)}"))

    acts = for {f, s} <- stmts, s.type == "act", into: %{}, do: {Authored.claim_id(f.stem, s.id), {f, s}}

    closed =
      Enum.reduce(files, %{}, fn f, acc ->
        Enum.reduce(f.parsed.carry, acc, fn {cid, st, _, _}, acc ->
          if st in ["done", "dropped"], do: Map.put_new(acc, cid, {st, f.date}), else: acc
        end)
      end)

    replaced = Record.replaced(r)
    done = for {c, {"done", _}} <- closed, Map.has_key?(acts, c), do: c
    dropped = for {c, {"dropped", _}} <- closed, Map.has_key?(acts, c), do: c
    swapped = for c <- Map.keys(acts), not Map.has_key?(closed, c), MapSet.member?(replaced, c), do: c
    open = map_size(acts) - length(done) - length(dropped) - length(swapped)
    IO.puts("decisions: #{map_size(acts)}; done #{length(done)}, dropped #{length(dropped)}, replaced #{length(swapped)}, open #{open}")

    if done != [] do
      ds = done |> Enum.map(fn c -> {f, _} = acts[c]; age(Date.from_iso8601!(elem(closed[c], 1)), f.date) end) |> Enum.sort()
      IO.puts("  days from decision to done: median #{Enum.at(ds, div(length(ds), 2))}, max #{List.last(ds)}")
    end

    today = Date.utc_today() |> Date.to_iso8601()
    dated = for {c, {_, s}} <- acts, by = s.fields["by"], by not in [nil, ""], do: {c, by}
    met = Enum.count(dated, fn {c, by} -> c in done and elem(closed[c], 1) <= by end)
    late = Enum.count(dated, fn {c, by} -> (c in done and elem(closed[c], 1) > by) or (not Map.has_key?(closed, c) and today > by) end)
    IO.puts("  with a date: #{length(dated)}; met #{met}, late or past due #{late}")
    IO.puts("direction candidates: #{Enum.sum(Enum.map(files, &length(&1.parsed.direction)))}")

    against = for {f, s} <- stmts, {"against", ref} <- s.rels, do: {Authored.claim_id(f.stem, s.id), Record.resolve(f, ref)}
    live = Enum.reject(against, fn {a, b} -> MapSet.member?(replaced, a) or MapSet.member?(replaced, b) end)
    IO.puts("challenges: #{length(against)} against-links; #{length(live)} still standing (neither side replaced)")

    did =
      for {_, s} <- stmts, s.type == "did", t <- (case Authored.terms(s) do [] -> ["(no term)"]; ts -> ts end), do: t

    if did != [] do
      IO.puts("work recorded (did), by term: " <>
                (did |> Enum.frequencies() |> Enum.sort_by(&(-elem(&1, 1))) |> Enum.map_join(", ", fn {k, v} -> "#{k} #{v}" end)))
    end

    0
  end

  ## helpers

  defp titles(r) do
    from_files = for f <- r.files, s <- f.parsed.statements, into: %{}, do: {Authored.claim_id(f.stem, s.id), s.body}
    Map.merge(Map.new(r.nodes, fn {id, n} -> {id, n["title"]} end), from_files)
  end

  defp age(d0, made) when is_binary(made) do
    case Date.from_iso8601(String.slice(made, 0, 10)) do
      {:ok, d} -> Date.diff(d0, d)
      _ -> nil
    end
  end

  defp age(_, _), do: nil

  defp git(r, args) do
    case System.cmd("git", ["-C", r.root | args], stderr_to_stdout: true) do
      {out, 0} -> String.trim(out)
      {out, _} -> "error: " <> String.trim(out)
    end
  end

  defp exist(files) do
    case Enum.reject(files, &File.regular?/1) do
      [] -> :ok
      missing ->
        err("no such file: #{Enum.join(missing, ", ")}")
        2
    end
  end

  defp usage(text) do
    err("usage: " <> text)
    2
  end

  defp err(text), do: IO.puts(:stderr, text)
end
