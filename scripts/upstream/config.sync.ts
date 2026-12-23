import fs from 'node:fs'
import path from 'node:path'

import { test } from 'vitest'

import { list, pairs } from './elixir'
import { getDefaultConfig } from './src'

test('writes the default config', () => {
    const config = getDefaultConfig() as any
    const version = process.env.VERSION

    fs.writeFileSync(
        path.join(process.env.OUT!, 'default_config.ex'),
        `defmodule TwMerge.DefaultConfig do
  @moduledoc false
  # Written by scripts/sync_upstream.sh. Edit upstream's version there, not this.

  @doc "The tailwind-merge release this is."
  def version, do: "${version}"

  def config do
    %{
      theme: ${pairs(config.theme)},
      class_groups: ${pairs(config.classGroups)},
      conflicting_class_groups: ${pairs(config.conflictingClassGroups)},
      conflicting_class_group_modifiers: ${pairs(config.conflictingClassGroupModifiers)},
      postfix_lookup_class_groups: ${list(config.postfixLookupClassGroups)},
      order_sensitive_modifiers: ${list(config.orderSensitiveModifiers)}
    }
  end
end
`,
    )
})
