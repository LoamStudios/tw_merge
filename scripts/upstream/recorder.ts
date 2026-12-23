import * as upstream from './src'
import { list, pairs, string, validatorName } from './elixir'

export * from './src'

/** The Elixir terms this test file has produced; `recorder.setup.ts` writes them. */
export const cases = new Set<string>()

const recorded =
    (merge: (...args: any[]) => string, options: string) =>
    (...args: any[]) => {
        const result = merge(...args)
        cases.add(`{:merge, ${options}, ${string(upstream.twJoin(...args))}, ${string(result)}},`)
        return result
    }

export const twMerge = recorded(upstream.twMerge, '[]')

export const extendTailwindMerge = (...configs: any[]) => {
    const merge = (upstream.extendTailwindMerge as any)(...configs)
    const options = configs.length === 1 ? extension(configs[0]) : undefined
    return options === undefined ? merge : recorded(merge, options)
}

export const validators = Object.fromEntries(
    Object.entries(upstream.validators).map(([name, validator]) => [
        name,
        (value: string) => {
            const result = (validator as any)(value)
            if (typeof value !== 'string') return result
            cases.add(`{:validator, :${validatorName(name)}, ${string(value)}, ${result}},`)
            return result
        },
    ]),
) as typeof upstream.validators

/** An extension as `TwMerge.Config` options, or undefined when it holds code. */
const extension = (config: any) => {
    if (typeof config === 'function' || config.experimentalParseClassName) return undefined

    const changes = (change: any = {}) =>
        `[${Object.entries<any>(change)
            .map(([key, value]) => {
                const name = key.replace(/[A-Z]/g, (letter) => '_' + letter.toLowerCase())
                return `${name}: ${Array.isArray(value) ? list(value) : pairs(value)}`
            })
            .join(', ')}]`

    try {
        const prefix = config.prefix ? `prefix: ${string(config.prefix)}, ` : ''
        return `[${prefix}extend: ${changes(config.extend)}, override: ${changes(config.override)}]`
    } catch {
        return undefined
    }
}
