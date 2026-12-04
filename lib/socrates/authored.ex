defmodule Socrates.Authored do
  @moduledoc """
  An authored file: statements written by hand in the bracket notation,
  under a scheme's questions (spec/authoring-v0.md). `parse/1` reads one into
  a map; it records form errors it meets on the way, and `Socrates.Record`
  runs the rest of the gate, which needs the record around the file.

      scheme: journal/1

      ## decided — What do I decide?

      [act_1](attest_2, against claim:x) *stratta verification* goes first
        done: the first change is verified
  """

  alias Socrates.Scheme

  @types ~w(attest infer act did ref def)
  @relations %{
    "against" => "contradicts",
    "replaces" => "supersedes",
    "refines" => "refines",
    "supports" => "supports"
  }
  @fields %{
    "act" => ~w(done by to title),
    "did" => ~w(evidence title),
    "attest" => ~w(kind title),
    "infer" => ~w(title),
    "ref" => ~w(at title),
    "def" => ~w(title)
  }
  @agent_fields ~w(said_by source)

  @stmt ~r/^\[([a-z]+)_(\w*)\](?:\(([^)]*)\))?\s*(.*)$/
  @field ~r/^\s{2,}([a-z_]+):\s*(.*)$/
  @carry ~r/^(claim:[a-z0-9-]+):?\s+(done|dropped|open)\s*(?:\(([^)]*)\))?\s*$/
  @direction ~r/^(act_\d+):\s*(\S.*)$/
  @def_body ~r/^\*([^*]+)\*\s*:\s*(\S.*)$/

  def types, do: @types
  def relations, do: @relations
  def fields(type, scheme), do: Map.get(@fields, type, []) ++ if(Scheme.operator?(scheme), do: [], else: @agent_fields)

  @doc "True when the file's first line names a scheme."
  def authored?(path) do
    case File.open(path, [:read, :utf8]) do
      {:ok, io} ->
        result = first_line(io)
        File.close(io)
        result != nil and String.starts_with?(result, "scheme:")

      _ ->
        false
    end
  end

  defp first_line(io) do
    case IO.read(io, :line) do
      :eof -> nil
      {:error, _} -> nil
      line ->
        case String.trim(strip_comments(line)) do
          "" -> first_line(io)
          t -> t
        end
    end
  end

  @doc "The date a file's name starts with, YYYY-MM-DD, or nil."
  def date(path) do
    case Regex.run(~r/^(\d{4}-\d{2}-\d{2})/, Path.basename(path)) do
      [_, d] -> d
      _ -> nil
    end
  end

  @doc "A statement's claim id, from its file's name and its local id."
  def claim_id(stem, local), do: "claim:" <> stem <> "-" <> String.replace(local, "_", "-")

  @doc """
  The terms a statement uses: every `*…*` span in its body (loadout v0's term
  rule). A def's own coined term, before the colon, is not a use.
  """
  def terms(%{type: "def", def_body: b}) when is_binary(b), do: Socrates.Statement.terms_in(b)
  def terms(%{type: "def"}), do: []
  def terms(%{body: b}), do: Socrates.Statement.terms_in(b)

  @doc "The def a term resolves to."
  def term_id(term), do: "def:" <> slug(term)

  def slug(s), do: s |> String.downcase() |> String.replace(~r/[^a-z0-9]+/, "-") |> String.trim("-")

  @doc "Parse an authored file's text."
  def parse(text) do
    init = %{
      scheme_id: nil,
      scheme: nil,
      sections: [],
      headings: %{},
      statements: [],
      direction: [],
      carry: [],
      nones: MapSet.new(),
      findings: [],
      section: nil,
      open: false
    }

    st =
      text
      |> String.split("\n")
      |> Enum.with_index(1)
      |> Enum.reduce(init, &line/2)

    %{
      st
      | statements: Enum.reverse(st.statements),
        sections: Enum.reverse(st.sections),
        direction: Enum.reverse(st.direction),
        carry: Enum.reverse(st.carry),
        findings: Enum.reverse(st.findings)
    }
  end

  defp strip_comments(s), do: Regex.replace(~r/\s*<!--.*?-->/, s, "")

  defp line({raw0, i}, st) do
    raw = raw0 |> strip_comments() |> String.trim_trailing()
    t = String.trim(raw)
    kind = Scheme.kind(st.scheme, st.section)

    cond do
      t == "" ->
        st

      st.scheme_id == nil ->
        case Regex.run(~r/^scheme:\s*(\S+)$/, t) do
          [_, id] ->
            %{st | scheme_id: id, scheme: Scheme.get(id)}

          _ ->
            %{err(st, "E_SCHEME", "line #{i}", "the first line names the scheme: 'scheme: <id>'") | scheme_id: ""}
        end

      st.section == nil and String.starts_with?(raw, "# ") ->
        st

      String.starts_with?(raw, "## ") ->
        rest = String.slice(raw, 3..-1//1) |> String.trim()
        id = rest |> String.split() |> List.first("") |> String.downcase()
        st = %{st | section: id, open: false, sections: [id | st.sections], headings: Map.put_new(st.headings, id, rest)}

        if st.scheme != nil and Scheme.section(st.scheme, id) == nil do
          err(st, "E_SECTION", "line #{i}", "no section '#{id}' in #{st.scheme_id}; its sections are #{Enum.join(Scheme.section_ids(st.scheme), ", ")}")
        else
          st
        end

      st.section == nil ->
        err(st, "E_STRAY", "line #{i}", "text before the first section")

      kind == "prose" ->
        st

      String.downcase(t) == "none" ->
        %{st | nones: MapSet.put(st.nones, st.section), open: false}

      kind == "direction" ->
        case Regex.run(@direction, t) do
          [_, act, line_of_work] -> %{st | direction: [{act, line_of_work, i} | st.direction]}
          _ -> err(st, "E_DIRECTION", "line #{i}", "write 'none', or one line per decision: 'act_<n>: <line of work in direction.md>'")
        end

      kind == "carry" ->
        case Regex.run(@carry, t) do
          [_, cid, status | refs] ->
            refs = refs |> List.first("") |> split_list()
            %{st | carry: [{cid, status, refs, i} | st.carry]}

          _ ->
            err(st, "E_CARRY", "line #{i}", "write 'claim:<id> done|dropped|open', with '(<ids>)' after done or dropped")
        end

      st.open and Regex.match?(@field, raw) ->
        [_, key, val] = Regex.run(@field, raw)
        [s | rest] = st.statements

        st = if Map.has_key?(s.fields, key), do: err(st, "E_FIELD", s.id, "field '#{key}' given twice"), else: st
        %{st | statements: [%{s | fields: Map.put(s.fields, key, String.trim(val))} | rest]}

      not String.starts_with?(raw, " ") and Regex.match?(@stmt, t) ->
        [_, type, n, rels, body] = Regex.run(@stmt, t)
        statement(st, type, n, rels, String.trim(body), i)

      true ->
        %{err(st, "E_STRAY", "line #{i}", "not a statement; prose belongs in a prose section") | open: false}
    end
  end

  defp statement(st, type, n, rels, body, i) do
    {parsed, st} =
      rels
      |> split_list()
      |> Enum.reduce({[], st}, fn item, {acc, st} ->
        case String.split(item) do
          [rel, ref] when is_map_key(@relations, rel) -> {[{rel, ref} | acc], st}
          [ref] -> {[{"depends", ref} | acc], st}
          _ -> {acc, err(st, "E_REL", "#{type}_#{n}", "'#{item}': a reference is an id, or one of #{Enum.join(Map.keys(@relations), ", ")} and an id")}
        end
      end)

    s = %{
      id: "#{type}_#{n}",
      type: type,
      n: n,
      body: body,
      section: st.section,
      line: i,
      fields: %{},
      rels: Enum.reverse(parsed),
      term: nil,
      def_body: nil
    }

    {s, st} =
      if type == "def" do
        case Regex.run(@def_body, body) do
          [_, term, b] -> {%{s | term: String.trim(term), def_body: String.trim(b)}, st}
          _ -> {s, err(st, "E_DEF_FORM", s.id, "a def is written '[def_<n>] *term* : what it means'")}
        end
      else
        {s, st}
      end

    %{st | statements: [s | st.statements], open: true}
  end

  defp split_list(s), do: s |> String.split(",") |> Enum.map(&String.trim/1) |> Enum.reject(&(&1 == ""))

  defp err(st, code, where, detail), do: %{st | findings: [{:error, code, where, detail} | st.findings]}
end
