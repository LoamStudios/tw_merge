defmodule TwMerge.MixProject do
  use Mix.Project

  def project do
    [
      app: :tw_merge,
      version: "0.2.0",
      elixir: "~> 1.18",
      start_permanent: Mix.env() == :prod,
      deps: [],
      name: "TwMerge",
      description: description(),
      source_url: "https://github.com/LoamStudios/tw_merge",
      docs: docs(),
      test_ignore_filters: [~r"^test/support/"],
      package: package()
    ]
  end

  # Run "mix help compile.app" to learn about applications.
  def application do
    [
      extra_applications: [:logger]
    ]
  end

  defp package do
    [
      maintainers: ["Dung Nguyen"],
      licenses: ["MIT"],
      links: %{"GitHub" => "https://github.com/bluzky/tw_merge"},
      files: ~w(lib .formatter.exs mix.exs README*)
    ]
  end

  defp description do
    "Elixir utilities to merge TailwindCss classes"
  end

  defp docs do
    [
      main: "readme",
      extras: ["README.md"]
    ]
  end
end
