defmodule TwMerge.UpstreamTest do
  @moduledoc """
  Holds this library to tailwind-merge: the class lists and validator inputs
  `scripts/sync_upstream.sh` recorded from its tests, with the results it gave.
  """
  use ExUnit.Case, async: true

  @path Path.expand("support/upstream_cases.exs", __DIR__)
  @external_resource @path
  {cases, _} = Code.eval_file(@path)

  for {{:merge, options, input, expected}, index} <- Enum.with_index(cases) do
    test "merge #{index}: #{String.slice(input, 0, 120)}" do
      config = TwMerge.Config.new(unquote(Macro.escape(options)))
      assert TwMerge.merge(unquote(input), config) == unquote(expected)
    end
  end

  for {{:validator, name, value, expected}, index} <- Enum.with_index(cases) do
    test "#{name} #{index}: #{value}" do
      assert apply(TwMerge.Validators, unquote(name), [unquote(value)]) == unquote(expected)
    end
  end
end
