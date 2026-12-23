import path from 'node:path'

const here = import.meta.dirname

export default {
    resolve: {
        // Upstream's tests import the library as `../src`; hand them the recorder.
        alias: [{ find: /^\.\.\/src$/, replacement: path.join(here, 'recorder.ts') }],
    },
    test: {
        include: ['tests/**/*.test.ts', 'config.sync.ts'],
        // Not recorded: type tests, the class map's internal shape, and examples parsed from upstream's docs.
        exclude: ['tests/docs-examples.test.ts', 'tests/type-generics.test.ts', 'tests/class-map.test.ts'],
        setupFiles: [path.join(here, 'recorder.setup.ts')],
    },
}
