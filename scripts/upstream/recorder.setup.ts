import fs from 'node:fs'
import path from 'node:path'

import { afterAll, expect } from 'vitest'

import { cases } from './recorder'

afterAll(() => {
    if (cases.size === 0) return
    const directory = path.join(process.env.OUT!, 'cases')
    const file = path.basename(expect.getState().testPath!)
    fs.mkdirSync(directory, { recursive: true })
    fs.writeFileSync(path.join(directory, file), `# ${file}\n${[...cases].join('\n')}\n`)
})
