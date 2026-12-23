# TwMerge

Merges Tailwind CSS classes, so that of two classes that set the same thing the
last one stays:

```elixir
TwMerge.merge(["px-2 py-1 bg-red-500", "p-3 bg-(--brand)"])
# "p-3 bg-(--brand)"
```

An Elixir port of [tailwind-merge](https://github.com/dcastil/tailwind-merge),
for Tailwind CSS v4. `TwMerge.DefaultConfig.version/0` is the release it
follows. The tests hold it to the results of that release's own tests, except
those that configure the library with JavaScript functions.

LoamStudios' fork of [bluzky/tw_merge](https://github.com/bluzky/tw_merge),
which was extracted from
[Turboprop](https://github.com/leuchtturm-dev/turboprop/) and supports Tailwind
CSS v3.

## Installation

```elixir
def deps do
  [
    {:tw_merge, github: "LoamStudios/tw_merge", ref: "<commit>"}
  ]
end
```

Start `TwMerge.Cache` in your application, before anything that renders:

```elixir
children = [
  TwMerge.Cache
]
```

`TwMerge.Config` describes how to teach it your own classes and theme values.

## Following upstream

tailwind-merge is the only authority on what merges. To move to a new release:

```sh
scripts/sync_upstream.sh VERSION
mix test
```

The script rewrites the class groups (`lib/tw_merge/default_config.ex`) and the
test cases (`test/support/upstream_cases.exs`). A case that then fails is a
change to upstream's engine: port it into the module that names the file it came
from. Never add a rule upstream does not have.
