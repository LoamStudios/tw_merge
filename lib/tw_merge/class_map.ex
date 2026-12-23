defmodule TwMerge.ClassMap do
  @moduledoc false
  # Ports tailwind-merge's `class-group-utils.ts`: a tree keyed by the parts of a
  # class between its hyphens, each node holding the class group that ends there
  # and the validators to try on whatever is left.

  defstruct next: %{}, validators: [], group: nil

  def build(class_groups, theme) do
    Enum.reduce(class_groups, %__MODULE__{}, fn {group, definitions}, map ->
      add_all(map, definitions, group, theme)
    end)
  end

  defp add_all(node, definitions, group, theme),
    do: Enum.reduce(definitions, node, &add(&2, &1, group, theme))

  defp add(node, "", group, _theme), do: %{node | group: group}

  defp add(node, path, group, _theme) when is_binary(path) do
    update_part(node, String.split(path, "-"), &%{&1 | group: group})
  end

  defp add(node, {:theme, key}, group, theme),
    do: add_all(node, Map.get(theme, key, []), group, theme)

  defp add(node, {path, definitions}, group, theme) do
    update_part(node, String.split(path, "-"), &add_all(&1, definitions, group, theme))
  end

  defp add(node, validator, group, _theme) when is_atom(validator) do
    add_validator(node, Function.capture(TwMerge.Validators, validator, 1), group)
  end

  defp add(node, validator, group, _theme) when is_function(validator, 1),
    do: add_validator(node, validator, group)

  # The first validator to accept a value decides its group, so order matters.
  defp add_validator(node, validator, group),
    do: %{node | validators: node.validators ++ [{validator, group}]}

  defp update_part(node, [], fun), do: fun.(node)

  defp update_part(node, [part | rest], fun) do
    child = node.next |> Map.get(part, %__MODULE__{}) |> update_part(rest, fun)
    %{node | next: Map.put(node.next, part, child)}
  end

  @doc "The class group `class` belongs to, or nil when it is not a Tailwind class."
  def group(map, "[" <> rest = class) do
    if String.ends_with?(rest, "]"), do: arbitrary_property(rest), else: lookup(map, class)
  end

  def group(map, class), do: lookup(map, class)

  # `[mask-type:luminance]`: the property is its own group.
  defp arbitrary_property(rest) do
    case rest |> binary_part(0, byte_size(rest) - 1) |> String.split(":", parts: 2) do
      ["", _value] -> nil
      [property, _value] -> "arbitrary.." <> property
      [_no_colon] -> nil
    end
  end

  # A negative class such as `-inset-1` starts with an empty part.
  defp lookup(map, "-" <> rest), do: find(map, String.split(rest, "-"))
  defp lookup(map, class), do: find(map, String.split(class, "-"))

  defp find(node, []), do: node.group

  defp find(node, [part | rest] = parts) do
    with %__MODULE__{} = child <- Map.get(node.next, part),
         group when group != nil <- find(child, rest) do
      group
    else
      nil -> validate(node.validators, parts)
    end
  end

  defp validate([], _parts), do: nil

  defp validate(validators, parts) do
    value = Enum.join(parts, "-")
    Enum.find_value(validators, fn {validator, group} -> if validator.(value), do: group end)
  end
end
