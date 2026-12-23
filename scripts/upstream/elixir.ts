import { validators } from './src'

const names = new Map<unknown, string>(
    Object.entries(validators).map(([name, validator]) => [validator, validatorName(name)]),
)

/** `isArbitraryValue` to `arbitrary_value?` */
export function validatorName(name: string) {
    return name.replace(/^is/, '').replace(/(?!^)([A-Z])/g, '_$1').toLowerCase() + '?'
}

export const string = (value: string) => JSON.stringify(value).replaceAll('#{', '\\#{')

/** An item of a class group; throws on a function that is no named validator. */
const items = (item: any): string[] => {
    if (typeof item === 'string') return [string(item)]
    if (typeof item === 'function') {
        if (item.isThemeGetter) return [`{:theme, ${string(item.themeKey)}}`]
        const name = names.get(item)
        if (!name) throw new Error('unnamed validator')
        return [`:${name}`]
    }
    return Object.entries<any>(item).map(([key, value]) => `{${string(key)}, ${list(value)}}`)
}

export const list = (value: readonly unknown[]) => `[${value.flatMap(items).join(', ')}]`

export const pairs = (value: Record<string, readonly unknown[]>) =>
    `[${Object.entries(value)
        .map(([key, value]) => `{${string(key)}, ${list(value)}}`)
        .join(', ')}]`
