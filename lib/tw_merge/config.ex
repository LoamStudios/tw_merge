defmodule TwMerge.Config do
  @moduledoc """
  What `TwMerge.merge/2` knows about Tailwind's classes.

  Starts from `TwMerge.DefaultConfig` and takes the same changes as
  tailwind-merge's `extendTailwindMerge`:

    * `:prefix` - Tailwind's prefix, `"tw"` for `tw:flex`
    * `:extend` - adds to the defaults
    * `:override` - replaces a default by its key

  `:extend` and `:override` each take `:theme`, `:class_groups`,
  `:conflicting_class_groups` and `:conflicting_class_group_modifiers`, as maps
  or lists of pairs, and `:postfix_lookup_class_groups` and
  `:order_sensitive_modifiers`, as lists.

      TwMerge.Config.new(
        extend: [
          theme: %{"text" => ["caption"]},
          class_groups: %{"stack" => [{"stack", ["sm", "lg"]}]}
        ]
      )

  A class group is a list whose items are one of:

    * a string, the class itself
    * `{"prefix", items}`, for classes that share a prefix
    * `{:theme, "key"}`, the values of a theme scale
    * the name of a check in `TwMerge.Validators`, or a function of one argument
  """

  alias TwMerge.ClassMap
  alias TwMerge.DefaultConfig

  defstruct [
    :prefix,
    :class_map,
    :conflicting_class_groups,
    :conflicting_class_group_modifiers,
    :postfix_lookup_class_groups,
    :order_sensitive_modifiers
  ]

  @keyed [:theme, :class_groups, :conflicting_class_groups, :conflicting_class_group_modifiers]
  @lists [:postfix_lookup_class_groups, :order_sensitive_modifiers]

  @doc "Builds a config. Costly, so build it once and keep it."
  def new(opts \\ []) do
    config =
      DefaultConfig.config()
      |> change(opts[:override] || [], fn _old, new -> new end)
      |> change(opts[:extend] || [], &(&1 ++ &2))

    %__MODULE__{
      prefix: opts[:prefix],
      class_map: ClassMap.build(config.class_groups, Map.new(config.theme)),
      conflicting_class_groups: Map.new(config.conflicting_class_groups),
      conflicting_class_group_modifiers: Map.new(config.conflicting_class_group_modifiers),
      postfix_lookup_class_groups: config.postfix_lookup_class_groups,
      order_sensitive_modifiers: config.order_sensitive_modifiers
    }
  end

  @doc """
  The config built from the `:tw_merge` application environment. Built on first
  use and kept, so a later change to the environment has no effect.
  """
  def default do
    case :persistent_term.get(__MODULE__, nil) do
      nil ->
        config = :tw_merge |> Application.get_all_env() |> new()
        :persistent_term.put(__MODULE__, config)
        config

      config ->
        config
    end
  end

  defp change(config, changes, combine) do
    Enum.reduce(changes, config, fn
      {key, pairs}, config when key in @keyed ->
        Map.update!(config, key, &change_pairs(&1, pairs, combine))

      {key, list}, config when key in @lists ->
        Map.update!(config, key, &combine.(&1, list))
    end)
  end

  # The order of class groups decides which validator is tried first, so a
  # changed group keeps its place and a new one goes last.
  defp change_pairs(pairs, changes, combine) do
    Enum.reduce(changes, pairs, fn {key, new}, pairs ->
      case List.keyfind(pairs, key, 0) do
        {^key, old} -> List.keyreplace(pairs, key, 0, {key, combine.(old, new)})
        nil -> pairs ++ [{key, new}]
      end
    end)
  end
end
