defmodule Socrates.Scheme do
  @moduledoc """
  Schemes: fixed, versioned lists of questions an authored file answers
  (spec/authoring-v0.md, plan 0007 D4). Each is a JSON file in `schemes/`,
  compiled in, so the escript carries them.

  A scheme has an `id` (`journal/1`), an `author` (`operator`: what is
  written is ratified as written; `agent`: what is written is proposed), and
  `sections` in order. A section has an `id`, a `question`, and either
  `types` (the statement types it takes) or an `answer` form: `direction`,
  `carry` or `prose`.
  """

  @dir Path.expand("../../schemes", __DIR__)
  @files Path.wildcard(Path.join(@dir, "*.json"))
  for f <- @files, do: @external_resource(f)
  @schemes Map.new(@files, fn f ->
             s = JSON.decode!(File.read!(f))
             {s["id"], s}
           end)
  @listing Enum.join(@files)

  def __mix_recompile__?, do: Enum.join(Path.wildcard(Path.join(@dir, "*.json"))) != @listing

  @doc "The scheme with this id, or nil."
  def get(id), do: Map.get(@schemes, id)

  @doc "Every scheme, by id."
  def all, do: @schemes

  @doc "The section's answer form: `statements` unless the scheme says otherwise."
  def kind(nil, _), do: "statements"

  def kind(scheme, section_id) do
    case section(scheme, section_id) do
      nil -> "statements"
      s -> Map.get(s, "answer", "statements")
    end
  end

  def section(nil, _), do: nil
  def section(scheme, id), do: Enum.find(scheme["sections"], &(&1["id"] == id))

  def section_ids(nil), do: []
  def section_ids(scheme), do: Enum.map(scheme["sections"], & &1["id"])

  def operator?(scheme), do: scheme != nil and scheme["author"] == "operator"
end
