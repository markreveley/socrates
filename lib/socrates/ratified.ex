defmodule Socrates.Ratified do
  @moduledoc """
  `socrates ratified`: the script of plan ratified-in-threads (D3, D4, D7),
  as spec/ratify-v0.md defines it. It reads transcripts the export script
  wrote, finds the operator's ratify lines and the agent's labelled sentences,
  and writes one statement file per ratification into the record, one
  proposal file per sentence shown and not ratified into the proposals'
  dated folders, and nothing else. No judgment: every rule here is a pattern
  in the spec.

      socrates ratified --record DIR --proposed DIR [--check] [TRANSCRIPT...]

  Exit 0: done (refused lines are reported, and kept in the proposals).
  Exit 1: a check failed (a transcript that does not match its checksum, a
  statement in the record that its transcript no longer gives); nothing written.
  Exit 2: usage, or a transcript that is not committed.
  """

  @user_heading ~r/^## User(?: \((?:(\d{4}-\d{2}-\d{2}) )?(\d{2}:\d{2})\))?$/
  @agent_heading ~r/^## Claude$/
  @checksum ~r/^- turns: sha256:([0-9a-f]{64})$/m
  @labelled ~r/^\[([1-9][0-9]*)\] (rule|definition of \*([^*]+)\*)(?:, rests on (.+?))?: (.*)$/u
  @own ~r/^["“”](.*)["“”] ratify(?: (.+))?$/iu
  @ratify ~r/^ratify (.+)$/i
  @reject ~r/^reject (\S+)(?: (.*))?$/i
  @marked ~r/\*([^*]+)\*/u
  @numbers ~w(one two three four five six seven eight nine ten eleven twelve thirteen fourteen fifteen sixteen seventeen eighteen nineteen twenty)

  def run(argv) do
    {opts, files, bad} = OptionParser.parse(argv, strict: [record: :string, proposed: :string, check: :boolean])

    cond do
      bad != [] -> fail("unknown option: #{elem(hd(bad), 0)}", 2)
      !opts[:record] or !opts[:proposed] -> fail("usage: socrates ratified --record DIR --proposed DIR [--check] [TRANSCRIPT...]", 2)
      true -> main(opts[:record], opts[:proposed], files, !!opts[:check])
    end
  catch
    {:fail, msg, code} ->
      IO.puts(:stderr, msg)
      code
  end

  defp fail(msg, code), do: throw({:fail, msg, code})

  ## Main

  defp main(record_dir, proposed_dir, files, check?) do
    root = git!(["rev-parse", "--show-toplevel"]) |> String.trim()
    cwd = File.cwd!()
    rel = fn p -> Path.relative_to(Path.expand(p, cwd), root) end
    record_rel = rel.(record_dir)
    proposed_rel = rel.(proposed_dir)
    base_url = github_url!()

    existing = load_record(root, record_rel)
    old_proposals = load_proposals(root, proposed_rel)
    named = for({_, s} <- existing, do: s["transcript"]) ++ Map.values(old_proposals)
    paths = Enum.uniq(Enum.map(files, rel) ++ named)

    transcripts = Enum.map(paths, &read_transcript!(root, &1))

    ordered = Enum.sort_by(transcripts, &{&1.first, &1.stem})
    {statements, reports} = derive(ordered, base_url)
    by_id = Map.new(statements, &{&1.id, &1})

    problems = check_record(root, existing, by_id)

    if problems != [] do
      Enum.each(problems, &IO.puts(:stderr, "check: " <> &1))
      fail("the record does not match its transcripts; nothing written", 1)
    end

    new = Enum.reject(statements, &Map.has_key?(existing, &1.id))

    unless check? do
      for s <- new do
        path = Path.join([root, record_rel, statement_path(s.id)])
        File.mkdir_p!(Path.dirname(path))
        File.write!(path, s.file)
        IO.puts("wrote #{Path.join(record_rel, statement_path(s.id))}")
      end

    end

    want = for t <- ordered, {path, text} <- proposals(t, reports[t.stem], base_url), into: %{}, do: {Path.join(proposed_rel, path), text}
    read = MapSet.new(ordered, & &1.path)

    for {path, text} <- Enum.sort(want), File.read(Path.join(root, path)) != {:ok, text} do
      if check? do
        IO.puts("proposal not up to date: #{path}")
      else
        File.mkdir_p!(Path.dirname(Path.join(root, path)))
        File.write!(Path.join(root, path), text)
        IO.puts("proposed #{path}")
      end
    end

    for {path, tr} <- Enum.sort(old_proposals), MapSet.member?(read, tr), not Map.has_key?(want, path) do
      if check? do
        IO.puts("proposal no longer open: #{path}")
      else
        File.rm!(Path.join(root, path))
        IO.puts("removed #{path}, no longer open")
      end
    end

    for t <- ordered, {line, text, reason} <- reports[t.stem].refused do
      IO.puts("refused #{t.path}:#{line}: #{text}: #{reason}")
    end

    if check? and new != [] do
      Enum.each(new, &IO.puts("not yet written: #{&1.id}"))
    end

    written = if check?, do: 0, else: length(new)
    IO.puts("#{map_size(existing) + written} statements in the record, #{written} new")
    0
  end

  ## Git

  defp git(args) do
    case System.cmd("git", args, stderr_to_stdout: true) do
      {out, 0} -> {:ok, out}
      {out, _} -> {:error, out}
    end
  end

  defp git!(args) do
    case git(args) do
      {:ok, out} -> out
      {:error, out} -> fail("git #{Enum.join(args, " ")}: #{String.trim(out)}", 2)
    end
  end

  defp github_url! do
    url = git!(["remote", "get-url", "origin"]) |> String.trim()

    case Regex.run(~r{github\.com[:/]([^/]+)/([^/]+?)(?:\.git)?/?$}, url) do
      [_, owner, repo] -> "https://github.com/#{owner}/#{repo}"
      _ -> fail("origin is not a GitHub repository: #{url}", 2)
    end
  end

  ## Reading a transcript

  defp read_transcript!(root, path) do
    full = Path.join(root, path)
    unless File.regular?(full), do: fail("#{path}: no such transcript", 2)

    {:ok, status} = git(["status", "--porcelain", "--", full])
    if status != "", do: fail("#{path}: commit the transcript first", 2)

    commit =
      case git(["log", "-1", "--format=%H", "--", full]) do
        {:ok, ""} -> fail("#{path}: commit the transcript first", 2)
        {:ok, out} -> String.trim(out)
        {:error, _} -> fail("#{path}: commit the transcript first", 2)
      end

    text = File.read!(full)

    start =
      case Regex.run(~r/^## (?:User|Claude)/m, text, return: :index) do
        [{i, _}] -> i
        nil -> fail("#{path}: no turns", 1)
      end

    {head, body} = String.split_at(text, start)

    case Regex.run(@checksum, head) do
      [_, sum] ->
        if sha256(body) != sum, do: fail("#{path}: the turns do not match the transcript's checksum; it was edited after it was written", 1)

      nil ->
        fail("#{path}: no checksum of the turns; not a transcript the export script wrote from the session's log", 1)
    end

    first_line = length(String.split(head, "\n"))
    lines = String.split(body, "\n") |> Enum.with_index(first_line)
    {events, first} = scan(lines, path)
    first || fail("#{path}: no dated operator turn", 1)

    %{path: path, stem: Path.basename(path, ".md"), commit: commit, events: events, first: first, lines: Map.new(lines, fn {l, n} -> {n, l} end)}
  end

  defp sha256(s), do: :crypto.hash(:sha256, s) |> Base.encode16(case: :lower)

  # One pass over the turns: each line that matches a form becomes an event.
  defp scan(lines, path) do
    init = %{kind: nil, turn: 0, date: nil, time: nil, fence: false, paste: false, own: 0, events: [], first: nil}

    st =
      Enum.reduce(lines, init, fn {line, n}, st ->
        cond do
          m = Regex.run(@user_heading, line) ->
            date = Enum.at(m, 1) |> blank_to(st.date)
            date || fail("#{path}:#{n}: an operator turn with no date before it", 1)
            st = %{st | kind: :user, turn: st.turn + 1, date: date, time: Enum.at(m, 2), fence: false, paste: false, own: 0}
            %{st | first: st.first || at(st)}

          Regex.match?(@agent_heading, line) ->
            %{st | kind: :agent, turn: st.turn + 1, fence: false, paste: false}

          st.kind == nil ->
            st

          fence?(line) ->
            %{st | fence: !st.fence}

          st.fence ->
            st

          st.kind == :user and String.trim(line) == "<!-- pasted -->" ->
            %{st | paste: true}

          st.kind == :user and String.trim(line) == "<!-- /pasted -->" ->
            %{st | paste: false}

          st.kind == :user and not st.paste ->
            user_line(String.trim(line), n, st)

          st.kind == :agent ->
            agent_line(String.trim(line), n, st)

          true ->
            st
        end
      end)

    {Enum.reverse(st.events), st.first}
  end

  defp blank_to(nil, d), do: d
  defp blank_to("", d), do: d
  defp blank_to(v, _), do: v

  defp fence?(line) do
    t = String.trim_leading(line)
    String.starts_with?(t, "```") or String.starts_with?(t, "~~~")
  end

  defp push(st, e), do: %{st | events: [e | st.events]}

  defp at(st), do: "#{st.date} #{st.time}"

  defp user_line(line, n, st) do
    l = String.replace(line, ~r/[.!]$/u, "")

    cond do
      m = Regex.run(@own, l) ->
        [_, words | rest] = m
        k = st.own + 1
        id = "t#{st.turn}" <> if(k > 1, do: "-#{k}", else: "")
        type = own_type(List.first(rest))
        st = %{st | own: k}
        push(st, %{ev: :own, line: n, text: line, words: words, type: type, id: id, date: st.date, at: at(st)})

      m = Regex.run(@ratify, l) ->
        case labels(Enum.at(m, 1)) do
          {:ok, ls} -> push(st, %{ev: :ratify, line: n, text: line, labels: ls, date: st.date, at: at(st)})
          :error -> st
        end

      m = Regex.run(@reject, l) ->
        case labels(Enum.at(m, 1)) do
          {:ok, [label]} -> push(st, %{ev: :reject, line: n, text: line, label: label, at: at(st)})
          _ -> st
        end

      true ->
        st
    end
  end

  defp own_type(nil), do: nil

  defp own_type(s) do
    s = String.trim(s)

    cond do
      String.downcase(s) == "rule" ->
        {:rule, nil}

      m = Regex.run(~r/^definition of (.+)$/iu, s) ->
        {:definition, m |> Enum.at(1) |> String.replace("*", "") |> String.trim() |> String.downcase()}

      true ->
        nil
    end
  end

  defp labels(s) do
    tokens = s |> String.split(~r/[,\s]+/u, trim: true) |> Enum.reject(&(String.downcase(&1) == "and"))

    parsed =
      Enum.map(tokens, fn t ->
        cond do
          Regex.match?(~r/^[1-9][0-9]*$/, t) -> String.to_integer(t)
          i = Enum.find_index(@numbers, &(&1 == String.downcase(t))) -> i + 1
          true -> nil
        end
      end)

    if tokens != [] and Enum.all?(parsed), do: {:ok, parsed}, else: :error
  end

  defp agent_line(line, n, st) do
    case Regex.run(@labelled, line) do
      [_, label, type, term, rests, words] ->
        bad =
          cond do
            String.contains?(words, "**") -> "its words hold bold (**)"
            String.contains?(words, "`") -> "its words hold a backtick"
            true -> nil
          end

        push(st, %{
          ev: :shown,
          line: n,
          date: st.date,
          text: line,
          label: String.to_integer(label),
          type: if(type == "rule", do: {:rule, nil}, else: {:definition, term |> String.trim() |> String.downcase()}),
          rests: if(rests == "", do: [], else: String.split(rests, ", ")),
          words: words,
          bad: bad
        })

      _ ->
        st
    end
  end

  ## Deriving the statements

  defp derive(transcripts, base_url) do
    {stmts, reports, _} =
      Enum.reduce(transcripts, {[], %{}, %{ids: MapSet.new(), terms: %{}}}, fn t, {acc, reports, rec} ->
        {new, report, rec} = derive_one(t, base_url, rec)
        {acc ++ new, Map.put(reports, t.stem, report), rec}
      end)

    {stmts, reports}
  end

  defp derive_one(t, base_url, rec) do
    shown = Enum.filter(t.events, &(&1.ev == :shown))
    counts = Enum.frequencies_by(shown, & &1.label)

    init = %{rec: rec, ruled: %{}, stmts: [], refused: [], why: %{}, own_open: []}

    st =
      Enum.reduce(t.events, init, fn
        %{ev: :shown}, st ->
          st

        %{ev: :reject} = e, st ->
          case label_state(e.label, e.line, shown, counts, st.ruled) do
            {:ok, _} -> %{st | ruled: Map.put(st.ruled, e.label, :rejected)}
            {:error, why} -> refuse(st, e, why)
          end

        %{ev: :ratify} = e, st ->
          Enum.reduce(e.labels, st, fn label, st ->
            with {:ok, s} <- label_state(label, e.line, shown, counts, st.ruled),
                 nil <- s.bad,
                 {:ok, stmt} <- make(t, base_url, st.rec, "#{label}", s.type, resolve(s.rests, t.stem), s.words, "agent", e, s.line) do
              add(st, stmt, label)
            else
              {:error, why} -> st |> refuse(e, "#{label}: #{why}") |> note(label, e, why)
              why when is_binary(why) -> st |> refuse(e, "#{label}: #{why}") |> note(label, e, why)
            end
          end)

        %{ev: :own, type: nil} = e, st ->
          why = "names no type: write `ratify rule` or `ratify definition of <term>`"
          %{refuse(st, e, why) | own_open: [{e, why} | st.own_open]}

        %{ev: :own} = e, st ->
          case make(t, base_url, st.rec, e.id, e.type, [], e.words, "operator", e, nil) do
            {:ok, stmt} -> add(st, stmt, nil)
            {:error, why} -> %{refuse(st, e, why) | own_open: [{e, why} | st.own_open]}
          end
      end)

    open =
      shown
      |> Enum.reject(&Map.has_key?(st.ruled, &1.label))
      |> Enum.map(fn s ->
        key = if counts[s.label] > 1, do: "#{s.label}-L#{s.line}", else: "#{s.label}"
        why = if counts[s.label] > 1, do: [{s.line, "label shown twice in the thread"}], else: []
        %{key: key, ev: s, by: "agent", type: s.type, rests: resolve(s.rests, t.stem), why: why ++ Enum.reverse(Map.get(st.why, s.label, []))}
      end)

    own_open =
      st.own_open
      |> Enum.reverse()
      |> Enum.map(fn {e, why} -> %{key: e.id, ev: e, by: "operator", type: e.type, rests: [], why: [{e.line, why}]} end)

    {Enum.reverse(st.stmts), %{open: open ++ own_open, refused: Enum.reverse(st.refused)}, st.rec}
  end

  defp refuse(st, e, why), do: %{st | refused: [{e.line, e.text, why} | st.refused]}

  defp note(st, label, e, why), do: %{st | why: Map.update(st.why, label, [{e.line, why}], &[{e.line, why} | &1])}

  defp add(st, stmt, label) do
    rec = %{st.rec | ids: MapSet.put(st.rec.ids, stmt.id)}
    rec = if stmt.term, do: %{rec | terms: Map.put(rec.terms, stmt.term, stmt.id)}, else: rec
    ruled = if label, do: Map.put(st.ruled, label, :ratified), else: st.ruled
    %{st | rec: rec, ruled: ruled, stmts: [stmt | st.stmts]}
  end

  defp label_state(label, line, shown, counts, ruled) do
    s = Enum.find(shown, &(&1.label == label))

    cond do
      Map.get(counts, label, 0) > 1 -> {:error, "label shown twice in the thread"}
      s == nil or s.line > line -> {:error, "label never shown earlier in the thread"}
      ruled[label] == :ratified -> {:error, "already ratified"}
      ruled[label] == :rejected -> {:error, "already rejected"}
      true -> {:ok, s}
    end
  end

  defp resolve(ids, stem), do: Enum.map(ids, &if(String.starts_with?(&1, "#"), do: stem <> &1, else: &1))

  defp make(t, base_url, rec, key, {type, term}, rests, words, by, e, shown_line) do
    id = "#{t.stem}##{key}"
    terms = @marked |> Regex.scan(words) |> Enum.map(fn [_, x] -> x |> String.trim() |> String.downcase() end) |> Enum.uniq()
    missing = Enum.reject(rests, &MapSet.member?(rec.ids, &1))
    undefined = Enum.reject(terms, &(&1 == term or Map.has_key?(rec.terms, &1)))

    cond do
      missing != [] -> {:error, "rests on #{Enum.join(missing, ", ")}, not in the record"}
      undefined != [] -> {:error, "marks #{Enum.map_join(undefined, ", ", &"*#{&1}*")}, which has no definition in the record"}
      term && Map.has_key?(rec.terms, term) -> {:error, "*#{term}* is already defined, by #{rec.terms[term]}"}
      true -> {:ok, %{id: id, term: term, file: render(t, base_url, id, type, term, rests, terms, by, e, shown_line, words)}}
    end
  end

  defp render(t, base_url, id, type, term, rests, terms, by, e, shown_line, words) do
    [
      "---",
      "id: #{id}",
      "type: #{type}",
      if(term, do: "term: #{term}"),
      "rests_on: [#{Enum.join(rests, ", ")}]",
      "terms: [#{Enum.join(terms, ", ")}]",
      "worded_by: #{by}",
      "date: #{e.date}",
      "transcript: #{t.path}",
      "line: #{e.line}",
      if(shown_line, do: "shown: #{shown_line}"),
      "source: #{base_url}/blob/#{t.commit}/#{t.path}?plain=1#L#{e.line}",
      "---",
      "",
      words,
      ""
    ]
    |> Enum.reject(&is_nil/1)
    |> Enum.join("\n")
  end

  defp statement_path(id) do
    [stem, key] = String.split(id, "#", parts: 2)
    Path.join(stem, key <> ".md")
  end

  ## The record and its checks (D7)

  defp load_record(root, record_rel) do
    Path.wildcard(Path.join([root, record_rel, "*", "*.md"]))
    |> Map.new(fn f ->
      text = File.read!(f)
      fields = for [_, k, v] <- Regex.scan(~r/^([a-z_]+): (.*)$/m, text), into: %{}, do: {k, v}
      fields = Map.merge(fields, %{"file" => f, "text" => text})
      id = fields["id"] || fail("#{Path.relative_to(f, root)}: not a statement file (no id)", 1)
      fields["transcript"] || fail("#{Path.relative_to(f, root)}: names no transcript", 1)
      {id, fields}
    end)
  end

  defp check_record(root, existing, by_id) do
    for {id, s} <- Enum.sort(existing), problem = check_one(root, id, s, by_id[id]), problem != nil, do: problem
  end

  defp check_one(root, id, s, derived) do
    rel = Path.relative_to(s["file"], root)
    pinned = ~r{/blob/[0-9a-f]+/}

    cond do
      derived == nil ->
        "#{id} (#{rel}): no ratification in its transcript gives this statement"

      statement_path(id) != Path.relative_to(s["file"], Path.dirname(Path.dirname(s["file"]))) ->
        "#{id} (#{rel}): the file is not where its id puts it"

      Regex.replace(pinned, s["text"], "/blob/C/") != Regex.replace(pinned, derived.file, "/blob/C/") ->
        "#{id} (#{rel}): the file differs from what its transcript gives"

      true ->
        check_commit(id, rel, s)
    end
  end

  # The commit a statement's link is pinned to must hold the same line, where
  # this clone has that commit (a shallow clone may not).
  defp check_commit(id, rel, s) do
    [_, commit] = Regex.run(~r{/blob/([0-9a-f]+)/}, s["source"] || "") || [nil, nil]

    with c when is_binary(c) <- commit,
         {:ok, _} <- git(["cat-file", "-e", "#{c}^{commit}"]),
         {:ok, text} <- git(["show", "#{c}:#{s["transcript"]}"]) do
      line = String.to_integer(s["line"])
      now = File.read!(Path.join(git!(["rev-parse", "--show-toplevel"]) |> String.trim(), s["transcript"]))
      if Enum.at(String.split(text, "\n"), line - 1) == Enum.at(String.split(now, "\n"), line - 1),
        do: nil,
        else: "#{id} (#{rel}): its pinned commit does not hold its line"
    else
      nil -> "#{id} (#{rel}): no pinned commit in its source"
      _ -> nil
    end
  end

  ## Proposals (D4): one file per sentence shown and not ratified

  # The files this script wrote: those in the proposals' folders that name a
  # transcript. The nodes written before the record name none, and are left alone.
  defp load_proposals(root, proposed_rel) do
    for f <- Path.wildcard(Path.join([root, proposed_rel, "*", "*.md"])),
        [_, tr] <- [Regex.run(~r/\A---\n(?:.*\n)*?transcript: (.+)\n/, File.read!(f))],
        into: %{},
        do: {Path.relative_to(f, root), tr}
  end

  defp proposals(t, %{open: open}, base_url) do
    first_date = t.first |> String.split(" ") |> hd()

    for p <- open do
      date = p.ev[:date] || first_date
      {type, term} = p.type || {"none", nil}
      terms = @marked |> Regex.scan(p.ev.words) |> Enum.map(fn [_, x] -> x |> String.trim() |> String.downcase() end) |> Enum.uniq()

      text =
        [
          "---",
          "id: #{t.stem}##{p.key}",
          "type: #{type}",
          if(term, do: "term: #{term}"),
          "rests_on: [#{Enum.join(p.rests, ", ")}]",
          "terms: [#{Enum.join(terms, ", ")}]",
          "worded_by: #{p.by}",
          "date: #{date}",
          "transcript: #{t.path}",
          "line: #{p.ev.line}",
          "source: #{base_url}/blob/#{t.commit}/#{t.path}?plain=1#L#{p.ev.line}",
          if(p.why != [], do: "refused:"),
          for({n, why} <- p.why, do: "  - \"line #{n}: #{String.replace(why, "\"", "'")}\""),
          "---",
          "",
          p.ev.words,
          ""
        ]
        |> List.flatten()
        |> Enum.reject(&is_nil/1)
        |> Enum.join("\n")

      {Path.join(date, "#{t.stem}-#{p.key}.md"), text}
    end
  end
end
