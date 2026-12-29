import { createHash } from 'node:crypto'
import { execFileSync } from 'node:child_process'
import { writeFileSync } from 'node:fs'
import { registerHooks } from 'node:module'
import { join, resolve } from 'node:path'
import { pathToFileURL } from 'node:url'

const HERE = import.meta.dirname

export type Patch = { file: string; from: string; to: string }

export async function openEngine(game: string, patches: Patch[] = []) {
  const source = resolve(process.argv[2] ?? join(HERE, '../../../', game))
  const packages = join(source, 'packages')
  registerHooks({
    resolve(specifier, context, next) {
      const own = specifier.match(/^@[\w-]+\/(engine|bots)$/)
      if (own) return next(pathToFileURL(join(packages, own[1], 'src/index.ts')).href, context)
      try {
        return next(specifier, context)
      } catch (error) {
        if (specifier.startsWith('.')) return next(`${specifier}.ts`, context)
        throw error
      }
    },
    load(url, context, next) {
      const loaded = next(url, context)
      const patch = patches.find((item) => url.endsWith(item.file))
      if (!patch) return loaded
      const code = String(loaded.source)
      if (!code.includes(patch.from)) throw new Error(`${patch.file} changed: check its patch`)
      return { ...loaded, source: code.replace(patch.from, patch.to) }
    },
  })
  const load = (name: string) => import(pathToFileURL(join(packages, name, 'src/index.ts')).href)
  return { source, engine: await load('engine'), bots: await load('bots') }
}

export function digest(data: unknown): string {
  return createHash('md5').update(JSON.stringify(data)).digest('hex').slice(0, 8)
}

export function save(game: string, source: string, groups: Record<string, unknown[]>): void {
  const commit = execFileSync('git', ['-C', source, 'rev-parse', 'HEAD'], { encoding: 'utf8' }).trim()
  const lines = Object.entries(groups).map(
    ([name, items]) => `"${name}":[\n${items.map((item) => JSON.stringify(item)).join(',\n')}\n]`,
  )
  writeFileSync(
    join(HERE, `../../tests/fixtures/${game}.json`),
    `{"commit":"${commit}",\n${lines.join(',\n')}\n}\n`,
  )
}
