#!/usr/bin/env bash
# Regenerates what this library takes from tailwind-merge at one release:
#
#   lib/tw_merge/default_config.ex   its class groups and their conflicts
#   test/support/upstream_cases.exs  inputs and results recorded from its tests
#
#   scripts/sync_upstream.sh 3.7.3
#
# Then run `mix test`. A failing case is a change to the engine to port from
# upstream's `src/lib`. Needs git, node, npx and mix.
set -euo pipefail

version="${1:?usage: scripts/sync_upstream.sh VERSION}"
root="$(cd "$(dirname "$0")/.." && pwd)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

git clone --quiet --depth 1 --branch "tailwind-merge@$version" \
  https://github.com/dcastil/tailwind-merge "$work/upstream"

package="$work/upstream/packages/tailwind-merge"
rm -f "$package"/vitest.config.* "$package"/vite.config.* "$package"/tsconfig.json
cp "$root"/scripts/upstream/* "$package/"
mkdir "$work/out"

cd "$package"
OUT="$work/out" VERSION="$version" npx --yes vitest@4 run --config vitest.sync.config.mjs

cp "$work/out/default_config.ex" "$root/lib/tw_merge/default_config.ex"
{
  echo "# Written by scripts/sync_upstream.sh from tailwind-merge $version's tests."
  echo "["
  cat "$work"/out/cases/*
  echo "]"
} > "$root/test/support/upstream_cases.exs"

cd "$root"
mix format lib/tw_merge/default_config.ex test/support/upstream_cases.exs
