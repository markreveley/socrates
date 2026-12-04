defmodule Socrates.Record do
  @moduledoc """
  A record: a repository that keeps statements as artifact-dag nodes in a
  `dag/` folder, beside the authored files they come from (plan 0007 D1).

  Configured by `socrates.json` at its root, every key optional:

      {"name": "direction", "operator": "mark", "dag": "dag", "authored": ["2026", "2027"]}

  `name` prefixes a node's `document` and `sources` (default: the folder's
  name); `operator` is who ratifies by writing (default `operator`); `dag`
  is the node folder; `authored` lists the folders, as globs from the root,
  searched for authored files (default: the whole repository).

  `check/2` is the gate over one authored file, with what needs the record:
  references, terms, carry, the narrow-term warning (D7) and the
  frozen check.
  """

  alias Socrates.{Authored, Scheme}

  defstruct [:root, :name, :operator, :dag, :authored, :rulings, nodes: %{}, files: [], added: %{}]

  @skip ~w(.git _build deps node_modules)

  ## Loading

  def load(root) do
    root = Path.expand(root)
    cfg_path = Path.join(root, "socrates.json")
    cfg = if File.exists?(cfg_path), do: JSON.decode!(File.read!(cfg_path)), else: %{}

    r = %__MODULE__{
      root: root,
      name: Map.get(cfg, "name", Path.basename(root)),
      operator: Map.get(cfg, "operator", "operator"),
      dag: Map.get(cfg, "dag", "dag"),
      authored: Map.get(cfg, "authored", ["."]),
      rulings: Map.get(cfg, "rulings", "rulings")
    }

    r = %{r | added: read_added(r)}
    %{r | nodes: read_nodes(r), files: read_files(r)}
  end

  defp read_nodes(r) do
    dag = Path.join(r.root, r.dag)

    (Path.wildcard(Path.join([dag, "claims", "*", "*.md"])) ++ Path.wildcard(Path.join([dag, "definitions", "*.md"])))
    |> Enum.reduce(%{}, fn p, acc ->
      case parse_node(File.read!(p)) do
        %{"id" => id} = n -> Map.put(acc, id, Map.put(n, "path", p))
        _ -> acc
      end
    end)
  end

  @doc "A node file's frontmatter, with its body under \"body\" and list fields as lists."
  def parse_node(text) do
    case String.split(text, ~r/^---\s*$/m, parts: 3) do
      ["", fm, body] ->
        fm
        |> String.split("\n")
        |> Enum.reduce(%{}, fn l, acc ->
          case Regex.run(~r/^([a-z_]+):\s*(.*)$/, l) do
            [_, k, v] -> Map.put(acc, k, value(String.trim(v)))
            _ -> acc
          end
        end)
        |> Map.put("body", String.trim(body))

      _ ->
        %{}
    end
  end

  defp value("[" <> _ = v), do: v |> String.trim_leading("[") |> String.trim_trailing("]") |> String.split(",") |> Enum.map(&String.trim/1) |> Enum.reject(&(&1 == ""))
  defp value("\"" <> _ = v), do: v |> String.trim("\"") |> String.replace("\\\"", "\"")
  defp value(v), do: v

  defp read_files(r) do
    r.authored
    |> Enum.flat_map(&Path.wildcard(Path.join([r.root, &1, "**", "*.md"])))
    |> Enum.uniq()
    |> Enum.reject(fn p -> skipped?(r, p) end)
    |> Enum.filter(&Authored.authored?/1)
    |> Enum.map(&file(r, &1))
    |> Enum.sort_by(& &1.key)
  end

  defp skipped?(r, p) do
    rel = Path.relative_to(p, r.root)
    parts = Path.split(rel)
    String.starts_with?(rel, r.dag <> "/") or Enum.any?(parts, &(&1 in @skip or String.starts_with?(&1, ".")))
  end

  @doc "One authored file, parsed, with its place in the record."
  def file(r, path) do
    path = Path.expand(path)
    stem = Path.basename(path, ".md")
    date = Authored.date(path)
    parsed = Authored.parse(File.read!(path))

    %{
      path: path,
      rel: Path.relative_to(path, r.root),
      stem: stem,
      date: date,
      key: {date || "", added(r, path), stem},
      parsed: parsed
    }
  end

  # Files of one day are ordered by the commit that first added them; a file not
  # yet committed comes after every committed one, and two such files of one
  # day by name.
  @uncommitted 9_999_999_999
  def uncommitted, do: @uncommitted

  defp added(r, path), do: Map.get(r.added, Path.relative_to(path, r.root), @uncommitted)

  # One git call for the whole record: relative path => the position, oldest
  # first, of the commit that first added it.
  defp read_added(r) do
    case System.cmd("git", ["-C", r.root, "log", "--reverse", "--diff-filter=A", "--name-only", "--format=%x40", "--"] ++ r.authored, stderr_to_stdout: true) do
      {out, 0} ->
        out
        |> String.split("\n", trim: true)
        |> Enum.reduce({0, %{}}, fn
          "@", {n, m} -> {n + 1, m}
          path, {n, m} -> {n, Map.put_new(m, path, n)}
        end)
        |> elem(1)

      _ ->
        %{}
    end
  end

  @doc "Where a day's rulings file goes: socrates.json's `rulings`, with {yyyy}, {mm} and {date} filled in."
  def rulings_dir(r, date) do
    [y, m, _] = String.split(date, "-")
    r.rulings |> String.replace("{yyyy}", y) |> String.replace("{mm}", m) |> String.replace("{date}", date)
  end

  def document(r, f), do: r.name <> "/" <> f.rel

  ## What holds

  @doc "Every node id something has replaced, from the dag and from authored files."
  def replaced(r) do
    from_dag = for {_, n} <- r.nodes, id <- List.wrap(n["supersedes"]), do: id
    from_files = for f <- r.files, counts?(r, f), s <- f.parsed.statements, {"replaces", ref} <- s.rels, do: resolve(f, ref)
    MapSet.new(from_dag ++ from_files)
  end

  defp counts?(r, f), do: Scheme.operator?(f.parsed.scheme) or ratified_file?(r, f)

  defp ratified_file?(r, f) do
    Enum.any?(f.parsed.statements, fn s -> get_in(r.nodes, [Authored.claim_id(f.stem, s.id), "ratified"]) not in [nil, ""] end)
  end

  @doc "Resolve a reference in file f to a node id."
  def resolve(f, ref) do
    cond do
      String.starts_with?(ref, "claim:") or String.starts_with?(ref, "def:") -> ref
      true -> Authored.claim_id(f.stem, ref)
    end
  end

  @doc """
  Decisions still open before `key`: acts in operator-authored files, and
  ratified acts in agent-authored ones, that no carry answer closed and
  nothing replaced.
  """
  def open_acts(r, key, exclude \\ nil) do
    earlier = Enum.filter(r.files, &(&1.key < key and &1.path != exclude))

    acts =
      for f <- earlier,
          s <- f.parsed.statements,
          s.type == "act",
          id = Authored.claim_id(f.stem, s.id),
          Scheme.operator?(f.parsed.scheme) or get_in(r.nodes, [id, "ratified"]) not in [nil, ""],
          do: id

    closed =
      MapSet.new(for f <- earlier, {cid, st, _, _} <- f.parsed.carry, st in ["done", "dropped"], do: cid)
      |> MapSet.union(replaced(%{r | files: earlier}))

    Enum.reject(acts, &MapSet.member?(closed, &1))
  end

  @doc "Ids defined anywhere: dag nodes, and statements and defs of authored files before `key`."
  def known_ids(r, key) do
    from_files =
      for f <- r.files, f.key < key, s <- f.parsed.statements do
        if s.type == "def" and s.term, do: "def:" <> Authored.slug(s.term), else: Authored.claim_id(f.stem, s.id)
      end

    MapSet.new(Map.keys(r.nodes) ++ from_files)
  end

  @doc "A def is narrow when it refines another def (D7)."
  def narrow?(r, def_id, local_defs \\ %{}) do
    refines = List.wrap(get_in(r.nodes, [def_id, "refines"])) ++ Map.get(local_defs, def_id, [])
    Enum.any?(refines, &String.starts_with?(&1, "def:"))
  end

  @doc "Decisions in force that use a term's def: nodes of kind decision, nothing replaced."
  def decisions_on(r, def_id) do
    replaced = replaced(r)

    for {id, n} <- r.nodes, n["kind"] == "decision", def_id in List.wrap(n["uses"]), not MapSet.member?(replaced, id), do: {id, n}
  end

  ## The gate

  @doc "Check one authored file against the record. Returns {file, findings}."
  def check(r, path) do
    f = file(r, path)
    p = f.parsed
    local = Map.new(p.statements, &{&1.id, &1})
    known = known_ids(r, f.key)

    local_defs =
      for s <- p.statements, s.type == "def", s.term, into: %{} do
        {"def:" <> Authored.slug(s.term), for({"refines", ref} <- s.rels, do: ref)}
      end

    findings =
      p.findings ++
        scheme_findings(p, f) ++
        statement_findings(r, f, local, known, local_defs) ++
        reference_findings(f, local, known, local_defs) ++
        cycle_findings(p.statements, local) ++
        direction_findings(p, local) ++
        carry_findings(r, f, local) ++
        frozen_findings(r, f) ++
        narrow_warnings(r, f, local_defs)

    {f, Enum.uniq(findings)}
  end

  defp e(code, where, detail), do: {:error, code, where, detail}
  defp w(code, where, detail), do: {:warning, code, where, detail}

  defp scheme_findings(p, f) do
    scheme = p.scheme

    cond do
      p.scheme_id in [nil, ""] ->
        []

      scheme == nil ->
        [e("E_SCHEME", "scheme", "'#{p.scheme_id}' is not a scheme this socrates knows: #{Enum.join(Map.keys(Scheme.all()), ", ")}")]

      true ->
        ids = Scheme.section_ids(scheme)
        seen = Enum.filter(p.sections, &(&1 in ids))

        dups = for id <- ids, Enum.count(seen, &(&1 == id)) > 1, do: e("E_SECTION", id, "section given twice")
        missing = for id <- ids, id not in seen, do: e("E_SECTION", id, "missing: every question is answered ('none' where nothing applies)")
        order = if Enum.filter(ids, &(&1 in seen)) != Enum.uniq(seen), do: [e("E_SECTION", "order", "the sections come in this order: #{Enum.join(ids, ", ")}")], else: []

        empty =
          for sec <- scheme["sections"],
              sec["id"] in seen,
              Map.get(sec, "answer", "statements") != "prose",
              not Map.get(sec, "may_be_empty", false),
              not answered?(p, sec),
              not MapSet.member?(p.nones, sec["id"]),
              do: e("E_EMPTY", sec["id"], "write 'none' if nothing applies")

        date = if f.date == nil, do: [e("E_DATE", "file", "the file's name starts with its date, YYYY-MM-DD")], else: []
        date ++ dups ++ missing ++ order ++ empty
    end
  end

  defp answered?(p, sec) do
    case Map.get(sec, "answer", "statements") do
      "direction" -> p.direction != []
      "carry" -> p.carry != []
      _ -> Enum.any?(p.statements, &(&1.section == sec["id"]))
    end
  end

  defp statement_findings(r, f, _local, known, local_defs) do
    p = f.parsed
    scheme = p.scheme
    ids = Enum.map(p.statements, & &1.id)

    dup_ids = for id <- Enum.uniq(ids -- Enum.uniq(ids)), do: e("E_DUP_ID", id, "id used twice in the file")

    per =
      Enum.flat_map(p.statements, fn s ->
        sec = Scheme.section(scheme, s.section)
        terms = Authored.terms(s)
        deps = for {"depends", _} <- s.rels, do: true

        [
          s.type not in Authored.types() && e("E_TYPE", s.id, "unknown type '#{s.type}'; the types are #{Enum.join(Authored.types(), ", ")}"),
          s.type in Authored.types() and not Regex.match?(~r/^\d+$/, s.n) && e("E_ID_FORM", s.id, "an id is #{s.type}_<n>"),
          sec != nil and Map.has_key?(sec, "types") and s.type not in sec["types"] &&
            e("E_TYPE_SECTION", s.id, "'#{s.section}' takes #{Enum.join(sec["types"], ", ")}"),
          s.body == "" && e("E_EMPTY", s.id, "no statement"),
          Map.has_key?(s.fields, "on") &&
            e("E_FIELD", s.id, "'on' is gone: a statement is about the terms it uses; write the term in its body, *like this*"),
          s.type == "act" and terms == [] && e("E_NO_TERM", s.id, "a decision says what it is about by using a defined term in its body: *term*"),
          s.type == "act" and s.fields["done"] in [nil, "", "?", "??", "???", "tbd", "TBD"] &&
            e("E_NO_DONE", s.id, "a decision states its done state: 'done: <what is true when it is done>'"),
          s.type == "act" and deps == [] && e("E_ACT_NO_DEPS", s.id, "a decision rests on what it follows from: give the ids in ( )"),
          s.type == "act" and s.fields["by"] not in [nil, ""] and not Regex.match?(~r/^\d{4}-\d{2}-\d{2}$/, s.fields["by"]) &&
            e("E_FIELD", s.id, "'by' is a date, YYYY-MM-DD"),
          s.type == "infer" and deps == [] && e("E_INFER_NO_DEPS", s.id, "a conclusion is drawn from something: give the ids in ( )"),
          s.type == "ref" and s.fields["at"] in [nil, ""] && e("E_REF_NO_ORIGIN", s.id, "a ref says where it points: 'at: <url or path>'"),
          sec != nil and sec["require_against"] == true and s.type != "ref" and not Enum.any?(s.rels, &(elem(&1, 0) == "against")) &&
            e("E_NO_AGAINST", s.id, "a challenge names what it pushes against: '(against <id>)'"),
          sec != nil and sec["require_replaces"] == true and not Enum.any?(s.rels, &(elem(&1, 0) == "replaces")) &&
            e("E_NO_REPLACES", s.id, "a revision names the proposal it replaces: '(replaces claim:<id>)'"),
          s.type == "def" and s.term != nil and Map.has_key?(r.nodes, "def:" <> Authored.slug(s.term)) and
            r.nodes["def:" <> Authored.slug(s.term)]["document"] != document(r, f) &&
            e("E_DUP_ID", s.id, "def:#{Authored.slug(s.term)} exists; use the term, *#{s.term}*, or refer to it")
        ]
        |> Enum.filter(& &1)
        |> Kernel.++(
          for t <- terms, id = Authored.term_id(t), not MapSet.member?(known, id), not Map.has_key?(local_defs, id) do
            e("E_TERM_UNDEF", s.id, "term *#{t}* has no def (#{id}); define it ([def_<n>] *#{t}* : …) or use one that exists")
          end
        )
        |> Kernel.++(
          for k <- Map.keys(s.fields), k != "on", k not in Authored.fields(s.type, scheme) do
            e("E_FIELD", s.id, "'#{k}' is not a field of #{s.type}; its fields are #{Enum.join(Authored.fields(s.type, scheme), ", ")}")
          end
        )
      end)

    dup_ids ++ per
  end

  defp reference_findings(f, local, known, local_defs) do
    for s <- f.parsed.statements, {rel, ref} <- s.rels, finding = ref_finding(s, rel, ref, local, known, local_defs), finding, do: finding
  end

  defp ref_finding(s, rel, ref, local, known, local_defs) do
    cond do
      Map.has_key?(local, ref) ->
        if rel == "depends" and local[ref].line >= s.line,
          do: e("E_DEP_ORDER", s.id, "rests on #{ref}, which comes after it; a later reason 'supports' instead")

      String.starts_with?(ref, "claim:") or String.starts_with?(ref, "def:") ->
        if not MapSet.member?(known, ref) and not Map.has_key?(local_defs, ref),
          do: e("E_DANGLING_DEP", s.id, "#{ref} is not in the record or an earlier authored file")

      true ->
        e("E_DANGLING_DEP", s.id, "#{ref} is not in the file")
    end
  end

  defp cycle_findings(statements, local) do
    graph =
      Map.new(statements, fn s ->
        {s.id, for({k, ref} <- s.rels, k in ["depends", "supports", "refines", "replaces"], Map.has_key?(local, ref), do: ref)}
      end)

    Enum.flat_map(Map.keys(graph), fn start -> walk(graph, start, [start]) end)
    |> Enum.map(fn path -> e("E_CYCLE", hd(path), Enum.join(path, " -> ")) end)
    |> Enum.uniq_by(fn {_, _, _, d} -> d |> String.split(" -> ") |> Enum.sort() end)
  end

  defp walk(graph, node, path) do
    Enum.flat_map(Map.get(graph, node, []), fn next ->
      cond do
        next == List.last(path) -> [Enum.reverse([next | path])]
        next in path -> []
        true -> walk(graph, next, [next | path])
      end
    end)
    |> Enum.take(1)
  end

  defp direction_findings(p, local) do
    for {act, _, _} <- p.direction, not (Map.has_key?(local, act) and local[act].type == "act"),
        do: e("E_DIRECTION", act, "not a decision in this file")
  end

  defp carry_findings(r, f, local) do
    p = f.parsed

    if p.scheme == nil or not Enum.any?(p.scheme["sections"], &(&1["answer"] == "carry")) do
      []
    else
      open = open_acts(r, f.key, f.path)
      listed = Enum.map(p.carry, &elem(&1, 0))
      replaced_here = MapSet.new(for s <- p.statements, {"replaces", ref} <- s.rels, do: ref)

      missing =
        for cid <- open, cid not in listed, not MapSet.member?(replaced_here, cid),
            do: e("E_CARRY", cid, "open decision not accounted for: done, dropped or open")

      bad =
        Enum.flat_map(p.carry, fn {cid, status, refs, _} ->
          [
            Enum.count(listed, &(&1 == cid)) > 1 && e("E_CARRY", cid, "listed twice"),
            cid not in open && e("E_CARRY", cid, "not an open decision from an earlier file"),
            status == "dropped" and refs == [] && e("E_CARRY", cid, "a dropped decision names why: '(<id>)', a statement in this file")
          ]
          |> Enum.filter(& &1)
          |> Kernel.++(for ref <- refs, not Map.has_key?(local, ref), do: e("E_CARRY", cid, "#{ref} is not in this file"))
        end)

      missing ++ bad
    end
  end

  @doc "Nodes already written from this file, by id."
  def written(r, f) do
    doc = document(r, f)
    for {id, n} <- r.nodes, n["document"] == doc, into: %{}, do: {id, n}
  end

  defp frozen_findings(r, f) do
    nodes = written(r, f)

    if nodes == %{} do
      []
    else
      wanted =
        Map.new(f.parsed.statements, fn s ->
          id = if s.type == "def" and s.term, do: "def:" <> Authored.slug(s.term), else: Authored.claim_id(f.stem, s.id)
          {id, if(s.type == "def", do: s.def_body, else: s.body)}
        end)

      changed =
        for {id, body} <- wanted, nodes[id] == nil or nodes[id]["body"] != body, do: id

      gone = for id <- Map.keys(nodes), not Map.has_key?(wanted, id), do: id

      case changed ++ gone do
        [] -> []
        ids -> [e("E_FROZEN", "file", "exported already, and these differ from what was written: #{Enum.join(Enum.sort(ids), ", ")}. Correct it in a new file, with 'replaces'")]
      end
    end
  end

  defp narrow_warnings(r, f, local_defs) do
    for s <- f.parsed.statements,
        s.type == "act",
        term <- Authored.terms(s),
        subject = Authored.term_id(term),
        narrow?(r, subject, local_defs),
        linked = MapSet.new(for {_, ref} <- s.rels, do: resolve(f, ref)),
        others = for({id, _} <- decisions_on(r, subject), not MapSet.member?(linked, id), not String.starts_with?(id, "claim:" <> f.stem <> "-"), do: id),
        others != [] do
      w("W_UNLINKED", s.id, "#{length(others)} decision(s) in force using *#{term}*, none linked (replaces, refines, against, or a dependency): #{others |> Enum.sort() |> Enum.join(", ")}")
    end
  end
end
