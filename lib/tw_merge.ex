defmodule TwMerge do
  @moduledoc """
  TwMerge adds efficient class joining and merging of TailwindCSS classes to Elixir.

  TailwindCSS class names are composable and allow specifying an infinite amount of different styles. Most components allow overriding class
  names, like as passing `class` attribute that then gets merged with the existing styles. This can result in class lists such as
  `text-white bg-red-500 bg-blue-300` where `text-white bg-red-500` is the preset style, and `bg-blue-300` is the override for that one
  specific button that needs to look slightly different.
  Styles based on class are applied according to the order _they are defined at in the stylesheet_. In this example, because TailwindCSS
  orders color definitions alphabetically, the override does not work. `blue` is defined before `red`, so the `bg-red-500` class takes
  precedence since it was defined later.

  In order to still allow overriding styles, TwMerge traverses the entire class list, creates a list of all classes and which
  conflicting groups of styles exist in them and gives precedence to the ones that were defined last _in the class list_, which, unlike the
  stylesheet, is in control of the user.


  ## Example

  ```elixir
  iex> merge("text-white bg-red-500 bg-blue-300")
  "text-white bg-blue-300"

  iex> merge(["px-2 py-1 bg-red hover:bg-dark-red", "p-3 bg-[#B91C1C]"])
  "hover:bg-dark-red p-3 bg-[#B91C1C]"
  ```

  ## Configuration

  The classes TwMerge knows are those of tailwind-merge #{TwMerge.DefaultConfig.version()}.
  Teach it a design system's own through the application environment, with the
  options `TwMerge.Config` lists:

  ```elixir
  config :tw_merge,
    extend: [theme: %{"text" => ["caption"]}]
  ```
  """

  alias TwMerge.Cache
  alias TwMerge.ClassMap
  alias TwMerge.ClassName
  alias TwMerge.Config

  @doc """
  Joins and merges a list of classes by the application's config: of those that
  set the same thing, the last one stays.

  Remembers the result in `TwMerge.Cache`, and raises `ArgumentError` when that
  is not running.
  """
  @spec merge(binary() | list()) :: binary()
  def merge(input) do
    classes = join(input)

    case Cache.retrieve(classes) do
      nil ->
        merged = do_merge(classes, Config.default())
        Cache.insert(classes, merged)
        merged

      merged ->
        merged
    end
  end

  @doc """
  Merges like `merge/1`, by a config from `TwMerge.Config.new/1`. Does not use
  the cache.
  """
  @spec merge(binary() | list(), %Config{}) :: binary()
  def merge(input, %Config{} = config), do: input |> join() |> do_merge(config)

  @doc """
  Joins a list of classes.
  """
  @spec join(binary() | list()) :: binary()
  def join(input) when is_binary(input), do: input
  def join(input) when is_list(input), do: do_join(input, "")
  def join(_), do: ""

  defp do_join("", result), do: result
  defp do_join(nil, result), do: result
  defp do_join([], result), do: result

  defp do_join(string, result) when is_binary(string), do: do_join([string], result)

  defp do_join([head | tail], result) do
    case to_value(head) do
      "" -> do_join(tail, result)
      value when result == "" -> do_join(tail, value)
      value -> do_join(tail, result <> " " <> value)
    end
  end

  defp to_value(value) when is_binary(value), do: value

  defp to_value(values) when is_list(values) do
    Enum.reduce(values, "", fn v, acc ->
      case to_value(v) do
        "" -> acc
        resolved_value when acc == "" -> resolved_value
        resolved_value -> acc <> " " <> resolved_value
      end
    end)
  end

  defp to_value(_), do: ""

  # Ports tailwind-merge's `merge-classlist.ts`. Walks from the last class to the
  # first, dropping any whose group a later one has taken.
  defp do_merge(classes, config) do
    classes
    |> String.split()
    |> Enum.reverse()
    |> Enum.reduce({[], MapSet.new()}, fn class, {kept, taken} ->
      case resolve(class, config) do
        nil ->
          {[class | kept], taken}

        {scope, group, postfix?} ->
          if MapSet.member?(taken, {scope, group}) do
            {kept, taken}
          else
            {[class | kept], take(taken, scope, [group | conflicts(group, postfix?, config)])}
          end
      end
    end)
    |> elem(0)
    |> Enum.join(" ")
  end

  # Classes conflict only within a scope: the same modifiers and importance.
  defp resolve(class, config) do
    with %ClassName{} = name <- ClassName.parse(class, config.prefix),
         {group, postfix?} <- group(name, config) do
      modifiers =
        name.modifiers
        |> ClassName.sort_modifiers(config.order_sensitive_modifiers)
        |> Enum.join(":")

      {{modifiers, name.important?}, group, postfix?}
    end
  end

  defp group(%{base: base, postfix_at: nil}, config), do: whole_group(base, config)

  # A `/` starts either a modifier, as in `text-lg/7`, or part of the value, as
  # in `w-1/2`.
  defp group(%{base: base, postfix_at: at}, config) do
    case ClassMap.group(config.class_map, binary_part(base, 0, at)) do
      nil ->
        whole_group(base, config)

      group ->
        whole =
          if group in config.postfix_lookup_class_groups,
            do: ClassMap.group(config.class_map, base)

        if whole in [nil, group], do: {group, true}, else: {whole, false}
    end
  end

  defp whole_group(base, config) do
    if group = ClassMap.group(config.class_map, base), do: {group, false}
  end

  defp conflicts(group, postfix?, config) do
    base = Map.get(config.conflicting_class_groups, group, [])

    if postfix?,
      do: base ++ Map.get(config.conflicting_class_group_modifiers, group, []),
      else: base
  end

  defp take(taken, scope, groups), do: Enum.reduce(groups, taken, &MapSet.put(&2, {scope, &1}))
end
