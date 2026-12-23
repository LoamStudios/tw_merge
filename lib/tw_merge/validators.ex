defmodule TwMerge.Validators do
  @moduledoc """
  The checks a class group makes on the part of a class after its name.

  Ports tailwind-merge's `validators.ts`, one function per validator. A class
  group names one by its atom, such as `:arbitrary_value?`.
  """

  @arbitrary_value ~r/^\[(?:(\w[\w-]*):)?(.+)\]$/i
  @arbitrary_variable ~r/^\((?:(\w[\w-]*):)?(.+)\)$/i
  @fraction ~r/^\d+(?:\.\d+)?\/\d+(?:\.\d+)?$/
  @tshirt_size ~r/^(\d+(\.\d+)?)?(xs|sm|md|lg|xl)$/
  @length_unit ~r/\d+(%|px|r?em|[sdl]?v([hwib]|min|max)|pt|pc|in|cm|mm|Q|cap|ch|ex|r?lh|cq(w|h|i|b|min|max))|\b(calc|min|max|clamp)\(.+\)|^--spacing\(.+\)|^0$/
  @font_relative_length ~r/^[+-]?(?:\d*\.)?\d+(?:[eE][+-]?\d+)?(?:r?ic|r(?:cap|ch|ex))$/
  @color_function ~r/^(rgba?|hsla?|hwb|(ok)?(lab|lch)|color-mix|color|light-dark|contrast-color|device-cmyk|--alpha)\(.+\)$/i
  @mask_position ~r/^(?:_*[+-]?(?:\d|\.\d)|[\w-]+\(|_*(?:inherit|initial|revert(?:-layer)?|unset)_*$)/i
  @shadow ~r/^(inset_)?-?((\d+)?\.?(\d+)[a-z]+|0)_-?((\d+)?\.?(\d+)[a-z]+|0)/
  @image ~r/^(url|image|image-set|cross-fade|element|(repeating-)?(linear|radial|conic)-gradient)\(.+\)$/

  # What JavaScript's `Number()` reads as a number.
  @decimal ~r/^[+-]?(?:\d+\.?\d*|\.\d+)(?:[eE][+-]?\d+)?$/
  @radix ~r/^0(?:[xX][0-9a-fA-F]+|[oO][0-7]+|[bB][01]+)$/
  @infinity ~r/^[+-]?Infinity$/

  def fraction?(value), do: value =~ @fraction

  def number?(value), do: value =~ @decimal or value =~ @radix or value =~ @infinity

  def integer?(value) do
    cond do
      value =~ @radix -> true
      value =~ @decimal -> whole?(value)
      true -> false
    end
  end

  def percent?(value),
    do: String.ends_with?(value, "%") and number?(binary_part(value, 0, byte_size(value) - 1))

  def tshirt_size?(value), do: value =~ @tshirt_size

  def any?(_value), do: true

  def any_non_arbitrary?(value),
    do: not arbitrary_value?(value) and not arbitrary_variable?(value)

  def named_container_query?("@container/" <> name), do: name != ""
  def named_container_query?("@container-size/" <> name), do: name != ""
  def named_container_query?("@container-normal/" <> name), do: name != ""
  def named_container_query?(_value), do: false

  def arbitrary_value?(value), do: value =~ @arbitrary_value
  def arbitrary_size?(value), do: arbitrary_value?(value, &size_label?/1, &never/1)
  def arbitrary_length?(value), do: arbitrary_value?(value, &(&1 == "length"), &length_only?/1)

  def arbitrary_mask_position?(value),
    do: arbitrary_value?(value, &(&1 != "color"), &mask_position?/1)

  def arbitrary_number?(value), do: arbitrary_value?(value, &(&1 == "number"), &number?/1)
  def arbitrary_weight?(value), do: arbitrary_value?(value, &weight_label?/1, &any?/1)
  def arbitrary_family_name?(value), do: arbitrary_value?(value, &(&1 == "family-name"), &never/1)
  def arbitrary_position?(value), do: arbitrary_value?(value, &position_label?/1, &never/1)
  def arbitrary_image?(value), do: arbitrary_value?(value, &image_label?/1, &(&1 =~ @image))
  def arbitrary_shadow?(value), do: arbitrary_value?(value, &(&1 == "shadow"), &(&1 =~ @shadow))

  def arbitrary_variable?(value), do: value =~ @arbitrary_variable
  def arbitrary_variable_length?(value), do: arbitrary_variable?(value, &(&1 == "length"), false)

  def arbitrary_variable_mask_position?(value),
    do: arbitrary_variable?(value, &(&1 != "color"), true)

  def arbitrary_variable_family_name?(value),
    do: arbitrary_variable?(value, &(&1 == "family-name"), false)

  def arbitrary_variable_position?(value),
    do: arbitrary_variable?(value, &position_label?/1, false)

  def arbitrary_variable_size?(value), do: arbitrary_variable?(value, &size_label?/1, false)
  def arbitrary_variable_image?(value), do: arbitrary_variable?(value, &image_label?/1, false)
  def arbitrary_variable_shadow?(value), do: arbitrary_variable?(value, &(&1 == "shadow"), true)
  def arbitrary_variable_weight?(value), do: arbitrary_variable?(value, &weight_label?/1, true)

  defp arbitrary_value?(value, label?, unlabelled?) do
    case Regex.run(@arbitrary_value, value) do
      [_, "", content] -> unlabelled?.(content)
      [_, label, _content] -> label?.(label)
      nil -> false
    end
  end

  defp arbitrary_variable?(value, label?, unlabelled) do
    case Regex.run(@arbitrary_variable, value) do
      [_, "", _content] -> unlabelled
      [_, label, _content] -> label?.(label)
      nil -> false
    end
  end

  defp whole?(value) do
    {mantissa, exponent} =
      case String.split(value, ["e", "E"]) do
        [mantissa] -> {mantissa, 0}
        [mantissa, exponent] -> {mantissa, String.to_integer(exponent)}
      end

    {whole, decimals} =
      case String.split(mantissa, ".") do
        [whole] -> {whole, ""}
        [whole, decimals] -> {whole, String.trim_trailing(decimals, "0")}
      end

    digits = String.trim_leading(whole, "+") |> String.trim_leading("-") |> Kernel.<>(decimals)
    zeros = byte_size(digits) - byte_size(String.trim_trailing(digits, "0"))

    zeros == byte_size(digits) or exponent + zeros >= byte_size(decimals)
  end

  # A color function holds percentages, which would otherwise read as lengths.
  defp length_only?(value),
    do:
      (value =~ @length_unit or value =~ @font_relative_length) and not (value =~ @color_function)

  defp mask_position?(value), do: value =~ @mask_position and not (value =~ @color_function)

  defp never(_value), do: false

  defp position_label?(label), do: label in ["position", "percentage"]
  defp image_label?(label), do: label in ["image", "url"]
  defp size_label?(label), do: label in ["length", "size", "bg-size"]
  defp weight_label?(label), do: label in ["number", "weight"]
end
