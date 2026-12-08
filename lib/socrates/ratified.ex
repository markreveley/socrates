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
  @labelled ~r/^\[([1-9][0-9]*)\] (rule|definition of \*([^*:]+)\*)((?:, [^:]*)?): (.*)$/u
  @own ~r/^["“”](.*)["“”] (ratify|propose)(?: ([^"“”]+))?$/iu
  @found_ref ~r/^([^#\s]*)#L([1-9][0-9]*)$/
  @fragment ~r/^["“]([^"“”]+)["”]$/u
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

    files_in_repo = git!(["ls-files"]) |> String.split("\n", trim: true)
    transcripts = with_reshown(root, files_in_repo, Enum.map(paths, &read_transcript!(root, &1)))
    ctx = %{base_url: base_url, found: found_map(root, files_in_repo, transcripts)}

    ordered = Enum.sort_by(transcripts, &{&1.first, &1.stem})
    {statements, reports, gone} = derive(ordered, ctx)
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

    want = for t <- ordered, {path, text} <- proposals(t, reports[t.stem], ctx, gone), into: %{}, do: {Path.join(proposed_rel, path), text}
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
      why = Map.get(gone, proposal_id(root, path), "ruled on in its thread")

      if check? do
        IO.puts("proposal no longer open: #{path}: #{why}")
      else
        File.rm!(Path.join(root, path))
        IO.puts("removed #{path}: #{why}")
      end
    end

    # Refusals are printed for the transcripts named on the command line, or
    # for all of them when none is named: an earlier thread's refusals are
    # not this run's news.
    named_here = MapSet.new(files, rel)

    for t <- ordered, files == [] or MapSet.member?(named_here, t.path), {line, text, reason} <- reports[t.stem].refused do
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
    init = %{kind: nil, turn: 0, date: nil, time: nil, fence: false, paste: false, own: 0, events: [], first: nil, turn_line: nil}

    st =
      Enum.reduce(lines, init, fn {line, n}, st ->
        cond do
          m = Regex.run(@user_heading, line) ->
            date = Enum.at(m, 1) |> blank_to(st.date)
            date || fail("#{path}:#{n}: an operator turn with no date before it", 1)
            st = %{st | kind: :user, turn: st.turn + 1, turn_line: n, date: date, time: Enum.at(m, 2), fence: false, paste: false, own: 0}
            %{st | first: st.first || at(st)}

          Regex.match?(@agent_heading, line) ->
            %{st | kind: :agent, turn: st.turn + 1, turn_line: n, fence: false, paste: false}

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
        [_, words, mode | rest] = m
        k = st.own + 1
        id = "t#{st.turn}" <> if(k > 1, do: "-#{k}", else: "")
        type_text = List.first(rest)
        type = own_type(type_text)
        st = %{st | own: k}
        push(st, %{ev: :own, mode: String.downcase(mode), line: n, text: line, words: words, type: type, type_text: type_text, id: id, date: st.date, at: at(st)})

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
    with [_, label, type, term, extras, words] <- Regex.run(@labelled, line),
         {:ok, x} <- clauses(extras) do
        bad =
          cond do
            String.contains?(words, "**") -> "its words hold bold (**)"
            String.contains?(words, "`") -> "its words hold a backtick"
            true -> nil
          end

        push(st, %{
          ev: :shown,
          line: n,
          turn_line: st.turn_line,
          date: st.date,
          text: line,
          label: String.to_integer(label),
          type: if(type == "rule", do: {:rule, nil}, else: {:definition, term |> String.trim() |> String.downcase()}),
          rests: x.rests,
          found: x.found,
          reshows: x.reshows,
          words: words,
          bad: bad
        })
    else
      _ -> st
    end
  end

  # The header's clauses after the type: rests on, found in, reshows, each at
  # most once, in any order, their items separated by ", ".
  defp clauses(""), do: {:ok, %{rests: [], found: [], reshows: []}}

  defp clauses(", " <> s) do
    keys = [{"rests on ", :rests}, {"found in ", :found}, {"reshows ", :reshows}]

    s
    |> String.split(", ")
    |> Enum.reduce_while({nil, %{}}, fn tok, {cur, acc} ->
      case Enum.find(keys, fn {kw, _} -> String.starts_with?(tok, kw) end) do
        {kw, k} ->
          if Map.has_key?(acc, k), do: {:halt, :error}, else: {:cont, {k, Map.put(acc, k, [String.replace_prefix(tok, kw, "")])}}

        nil when cur == nil ->
          {:halt, :error}

        nil ->
          {:cont, {cur, Map.update!(acc, cur, &(&1 ++ [tok]))}}
      end
    end)
    |> case do
      :error ->
        :error

      {_, acc} ->
        if Enum.any?(Map.values(acc), fn l -> Enum.any?(l, &(&1 == "" or (String.contains?(&1, " ") and not Regex.match?(@fragment, &1)))) end),
          do: :error,
          else: {:ok, Map.merge(%{rests: [], found: [], reshows: []}, acc)}
    end
  end

  defp clauses(_), do: :error

  ## Deriving the statements

  # Returns the statements, each transcript's report, and the proposals that
  # are gone though open in their thread: shown again in a later thread
  # (reshows), or whose words are already in the record.
  defp derive(transcripts, ctx) do
    init = %{ids: MapSet.new(), terms: %{}, open: MapSet.new(), superseded: %{}}

    {stmts, reports, rec} =
      Enum.reduce(transcripts, {[], %{}, init}, fn t, {acc, reports, rec} ->
        {new, report, rec} = derive_one(t, ctx, rec)
        {acc ++ new, Map.put(reports, t.stem, report), rec}
      end)

    dups =
      for t <- transcripts, p <- reports[t.stem].open, s = Enum.find(stmts, &same_words?(&1, p)), into: %{} do
        {"#{t.stem}##{p.key}", "its words are already in the record, as #{s.id}"}
      end

    shown_again = Map.new(rec.superseded, fn {id, by} -> {id, "shown again, as #{by}"} end)
    {stmts, reports, Map.merge(dups, shown_again)}
  end

  defp same_words?(s, p), do: s.words == p.ev.words and (p.type == nil or p.type == s.type)

  defp derive_one(t, ctx, rec) do
    shown = Enum.filter(t.events, &(&1.ev == :shown))
    counts = Enum.frequencies_by(shown, & &1.label)

    init = %{rec: rec, ruled: %{}, stmts: [], refused: [], why: %{}, own_open: []}

    st =
      Enum.reduce(t.events, init, fn
        %{ev: :shown} = e, st ->
          again = for id <- resolve(e.reshows, t.stem), MapSet.member?(st.rec.open, id), into: %{}, do: {id, "#{t.stem}##{e.label}"}
          put_in(st.rec.superseded, Map.merge(again, st.rec.superseded))

        %{ev: :reject} = e, st ->
          case label_state(e.label, e.line, shown, counts, st.ruled) do
            {:ok, _} -> %{st | ruled: Map.put(st.ruled, e.label, :rejected)}
            {:error, why} -> refuse(st, e, why)
          end

        %{ev: :ratify} = e, st ->
          Enum.reduce(e.labels, st, fn label, st ->
            with {:ok, s} <- label_state(label, e.line, shown, counts, st.ruled),
                 nil <- s.bad,
                 {:ok, stmt} <- make(t, ctx, st.rec, "#{label}", s.type, resolve(s.rests, t.stem), s.words, "agent", e, s) do
              add(st, stmt, label)
            else
              {:error, why} -> st |> refuse(e, "#{label}: #{why}") |> note(label, e, why)
              why when is_binary(why) -> st |> refuse(e, "#{label}: #{why}") |> note(label, e, why)
            end
          end)

        %{ev: :own, mode: "propose", type: nil, type_text: tt} = e, st when tt != nil ->
          why = "names a type that is neither rule nor definition of <term>"
          %{refuse(st, e, why) | own_open: [{e, [{e.line, why}]} | st.own_open]}

        %{ev: :own, mode: "propose"} = e, st ->
          %{st | own_open: [{e, []} | st.own_open]}

        %{ev: :own, type: nil} = e, st ->
          why = "names no type: write `ratify rule` or `ratify definition of <term>`, or `propose` to file it as a proposal"
          %{refuse(st, e, why) | own_open: [{e, [{e.line, why}]} | st.own_open]}

        %{ev: :own} = e, st ->
          case make(t, ctx, st.rec, e.id, e.type, [], e.words, "operator", e, nil) do
            {:ok, stmt} -> add(st, stmt, nil)
            {:error, why} -> %{refuse(st, e, why) | own_open: [{e, [{e.line, why}]} | st.own_open]}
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
      |> Enum.map(fn {e, why} -> %{key: e.id, ev: e, by: "operator", type: e.type, rests: [], why: why} end)

    open = open ++ own_open
    rec = %{st.rec | open: Enum.reduce(open, st.rec.open, &MapSet.put(&2, "#{t.stem}##{&1.key}"))}
    {Enum.reverse(st.stmts), %{open: open, refused: Enum.reverse(st.refused)}, rec}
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

  defp make(t, ctx, rec, key, {type, term}, rests, words, by, e, shown) do
    id = "#{t.stem}##{key}"
    terms = @marked |> Regex.scan(words) |> Enum.map(fn [_, x] -> x |> String.trim() |> String.downcase() end) |> Enum.uniq()
    missing = Enum.reject(rests, &MapSet.member?(rec.ids, &1))
    undefined = Enum.reject(terms, &(&1 == term or Map.has_key?(rec.terms, &1)))
    found = Enum.map((shown && shown.found) || [], &found_url(ctx, t, &1, shown))
    reshows = resolve((shown && shown.reshows) || [], t.stem)
    not_open = Enum.reject(reshows, &MapSet.member?(rec.open, &1))

    cond do
      missing != [] -> {:error, "rests on #{Enum.join(missing, ", ")}, not in the record"}
      undefined != [] -> {:error, "marks #{Enum.map_join(undefined, ", ", &"*#{&1}*")}, which has no definition in the record"}
      term && Map.has_key?(rec.terms, term) -> {:error, "*#{term}* is already defined, by #{rec.terms[term]}"}
      why = Enum.find_value(found, fn {:error, why} -> why; _ -> nil end) -> {:error, why}
      not_open != [] -> {:error, "reshows #{Enum.join(not_open, ", ")}, not a proposal open in an earlier thread"}
      true ->
        extra = %{found: for({:ok, u} <- found, do: u), reshows: reshows}
        {:ok, %{id: id, term: term, type: {type, term}, words: words, file: render(t, ctx.base_url, id, type, term, rests, terms, by, e, shown && shown.line, words, extra)}}
    end
  end

  defp render(t, base_url, id, type, term, rests, terms, by, e, shown_line, words, extra) do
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
      if(extra.found != [], do: "found_in: [#{Enum.join(extra.found, ", ")}]"),
      if(extra.reshows != [], do: "reshows: [#{Enum.join(extra.reshows, ", ")}]"),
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

  defp proposals(t, %{open: open}, ctx, gone) do
    first_date = t.first |> String.split(" ") |> hd()

    for p <- open, not Map.has_key?(gone, "#{t.stem}##{p.key}") do
      found = for ref <- Map.get(p.ev, :found, []), do: (case found_url(ctx, t, ref, p.ev) do {:ok, u} -> u; _ -> ref end)
      reshows = resolve(Map.get(p.ev, :reshows, []), t.stem)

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
          "source: #{ctx.base_url}/blob/#{t.commit}/#{t.path}?plain=1#L#{p.ev.line}",
          if(found != [], do: "found_in: [#{Enum.join(found, ", ")}]"),
          if(reshows != [], do: "reshows: [#{Enum.join(reshows, ", ")}]"),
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

  defp proposal_id(root, path) do
    case Regex.run(~r/^id: (.+)$/m, File.read!(Path.join(root, path))) do
      [_, id] -> id
      _ -> nil
    end
  end

  ## Other transcripts a thread points at

  # A sentence that reshows a proposal needs that proposal's thread read too,
  # so the result depends on the transcripts alone and not on which files
  # are in the proposals' folders.
  defp with_reshown(root, files, ts) do
    have = MapSet.new(ts, & &1.stem)

    more =
      for t <- ts, %{ev: :shown, reshows: ids} <- t.events, id <- ids, [stem, _] = String.split(id, "#", parts: 2),
          stem != "", not MapSet.member?(have, stem), path = located(files, stem), path != nil,
          tr = soft_read(root, path), tr != nil,
          do: tr

    more = Enum.uniq_by(more, & &1.stem)
    if more == [], do: ts, else: with_reshown(root, files, ts ++ more)
  end

  defp located(files, stem) do
    case Enum.filter(files, &(Path.basename(&1) == stem <> ".md")) do
      [path] -> path
      _ -> nil
    end
  end

  defp soft_read(root, path) do
    read_transcript!(root, path)
  catch
    {:fail, _, _} -> nil
  end

  # found in <transcript>#L<line>: any committed file of that name, which
  # need not be a transcript the export script wrote; the script checks only
  # that it is committed, unchanged, and has the line.
  defp found_map(root, files, ts) do
    stems =
      for(t <- ts, %{ev: :shown, found: refs} <- t.events, ref <- refs, [_, stem, _] <- [Regex.run(@found_ref, ref)],
        do: if(stem == "", do: t.stem, else: stem))
      |> Enum.uniq()

    Map.new(stems, fn stem ->
      {stem,
       case Enum.filter(files, &(Path.basename(&1) == stem <> ".md")) do
         [] -> {:error, "no committed file #{stem}.md in the repository"}
         [_, _ | _] -> {:error, "more than one file #{stem}.md in the repository"}
         [path] -> found_file(root, path)
       end}
    end)
  end

  defp found_file(root, path) do
    full = Path.join(root, path)

    with {:ok, ""} <- git(["status", "--porcelain", "--", full]),
         {:ok, c} when c != "" <- git(["log", "-1", "--format=%H", "--", full]) do
      text = File.read!(full)
      n = length(String.split(text, "\n")) - if(String.ends_with?(text, "\n"), do: 1, else: 0)
      {:ok, %{path: path, commit: String.trim(c), lines: n}}
    else
      _ -> {:error, "#{path} is not committed, or was changed since"}
    end
  end

  # found in "<fragment>": the one line of the same thread, before the turn
  # that shows the sentence, that holds those words.
  defp found_url(ctx, t, ref, shown) do
    cond do
      m = Regex.run(@fragment, ref) -> found_fragment(ctx, t, ref, Enum.at(m, 1), shown)
      true -> found_line(ctx, t, ref)
    end
  end

  defp found_fragment(ctx, t, ref, words, shown) do
    hits = for {n, l} <- Enum.sort(t.lines), n < shown.turn_line, String.contains?(l, words), do: n

    case hits do
      [n] -> {:ok, "#{ctx.base_url}/blob/#{t.commit}/#{t.path}?plain=1#L#{n}"}
      [] -> {:error, "found in #{ref}: no line before its turn holds it"}
      _ -> {:error, "found in #{ref}: #{length(hits)} lines before its turn hold it; quote more of the line"}
    end
  end

  defp found_line(ctx, t, ref) do
    case Regex.run(@found_ref, ref) do
      [_, stem, line] ->
        stem = if stem == "", do: t.stem, else: stem
        line = String.to_integer(line)

        case ctx.found[stem] do
          {:ok, f} when line <= f.lines -> {:ok, "#{ctx.base_url}/blob/#{f.commit}/#{f.path}?plain=1#L#{line}"}
          {:ok, f} -> {:error, "found in #{ref}: #{f.path} has no line #{line}"}
          {:error, why} -> {:error, "found in #{ref}: #{why}"}
        end

      _ ->
        {:error, "found in #{ref}: not of the form <transcript>#L<line> or \"<words of an earlier line>\""}
    end
  end
end
