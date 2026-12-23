defmodule TwMerge.ClassName do
  @moduledoc false
  # Ports tailwind-merge's `parse-class-name.ts` and `sort-modifiers.ts`.

  defstruct [:base, :postfix_at, modifiers: [], important?: false]

  @doc """
  Splits a class into its modifiers and base.

  `postfix_at` is the byte in `base` where a `/` modifier starts, or nil.
  Returns nil for a class without the configured prefix.
  """
  def parse(class, nil), do: parse(class)

  def parse(class, prefix) do
    prefix = prefix <> ":"

    if String.starts_with?(class, prefix) do
      class |> binary_part(byte_size(prefix), byte_size(class) - byte_size(prefix)) |> parse()
    end
  end

  defp parse(class) do
    {modifiers, start, postfix_at} = scan(class, class, 0, {0, 0}, {[], 0, nil})
    rest = binary_part(class, start, byte_size(class) - start)
    leading? = String.starts_with?(rest, "!")

    {base, important?} =
      cond do
        String.ends_with?(rest, "!") -> {binary_part(rest, 0, byte_size(rest) - 1), true}
        leading? -> {binary_part(rest, 1, byte_size(rest) - 1), true}
        true -> {rest, false}
      end

    postfix_at =
      if postfix_at && postfix_at > start do
        postfix_at - start - if(leading?, do: 1, else: 0)
      end

    %__MODULE__{
      modifiers: Enum.reverse(modifiers),
      base: base,
      important?: important?,
      postfix_at: if(postfix_at != 0, do: postfix_at)
    }
  end

  # `depth` counts open brackets and parentheses: a `:` or `/` inside either
  # belongs to a value.
  defp scan(<<>>, _class, _at, _depth, acc), do: acc

  defp scan(<<":", rest::binary>>, class, at, {0, 0}, {modifiers, start, postfix_at}) do
    scan(
      rest,
      class,
      at + 1,
      {0, 0},
      {[binary_part(class, start, at - start) | modifiers], at + 1, postfix_at}
    )
  end

  defp scan(<<"/", rest::binary>>, class, at, {0, 0}, {modifiers, start, _postfix_at}) do
    scan(rest, class, at + 1, {0, 0}, {modifiers, start, at})
  end

  defp scan(<<"[", rest::binary>>, class, at, {b, p}, acc),
    do: scan(rest, class, at + 1, {b + 1, p}, acc)

  defp scan(<<"]", rest::binary>>, class, at, {b, p}, acc),
    do: scan(rest, class, at + 1, {b - 1, p}, acc)

  defp scan(<<"(", rest::binary>>, class, at, {b, p}, acc),
    do: scan(rest, class, at + 1, {b, p + 1}, acc)

  defp scan(<<")", rest::binary>>, class, at, {b, p}, acc),
    do: scan(rest, class, at + 1, {b, p - 1}, acc)

  defp scan(<<"\\", char::utf8, rest::binary>>, class, at, depth, acc),
    do: scan(rest, class, at + 1 + byte_size(<<char::utf8>>), depth, acc)

  defp scan(<<quote, rest::binary>>, class, at, depth, acc) when quote in [?", ?'] do
    {rest, at} = skip_quoted(rest, quote, at + 1)
    scan(rest, class, at, depth, acc)
  end

  defp scan(<<_, rest::binary>>, class, at, depth, acc), do: scan(rest, class, at + 1, depth, acc)

  defp skip_quoted(<<>>, _quote, at), do: {<<>>, at}
  defp skip_quoted(<<quote, rest::binary>>, quote, at), do: {rest, at + 1}
  defp skip_quoted(<<"\\", _, rest::binary>>, quote, at), do: skip_quoted(rest, quote, at + 2)
  defp skip_quoted(<<_, rest::binary>>, quote, at), do: skip_quoted(rest, quote, at + 1)

  @doc """
  Sorts modifiers alphabetically, except that one whose position changes what
  the class selects stays where it is, and nothing moves past it.
  """
  def sort_modifiers(modifiers, order_sensitive) do
    modifiers
    |> Enum.chunk_by(&(String.starts_with?(&1, "[") or &1 in order_sensitive))
    |> Enum.flat_map(fn [first | _] = chunk ->
      if String.starts_with?(first, "[") or first in order_sensitive,
        do: chunk,
        else: Enum.sort(chunk)
    end)
  end
end
