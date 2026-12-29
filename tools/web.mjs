import { existsSync, mkdirSync, readFileSync, readdirSync, writeFileSync } from 'node:fs'
import { createServer } from 'node:http'
import { extname, join } from 'node:path'
import { gzipSync } from 'node:zlib'
import { ROOT, godot } from './godot.mjs'

const BASE = '/card-saga'
const OUTPUT = join(ROOT, 'build', 'web')
const TYPES = {
  '.html': 'text/html; charset=utf-8',
  '.js': 'text/javascript',
  '.wasm': 'application/wasm',
  '.png': 'image/png',
}

const args = process.argv.slice(2)
const port = Number(args[args.indexOf('--port') + 1]) || 5195

if (!args.includes('--no-export')) {
  mkdirSync(OUTPUT, { recursive: true })
  writeFileSync(join(ROOT, 'build', '.gdignore'), '')
  godot(['--import'])
  const { status } = godot(['--export-release', 'Web', join(OUTPUT, 'index.html')])
  if (status !== 0) process.exit(status ?? 1)
}

if (!existsSync(join(OUTPUT, 'index.html'))) {
  console.error('Missing web build. Run without --no-export.')
  process.exit(1)
}

const files = new Map(
  readdirSync(OUTPUT)
    .filter((name) => !name.startsWith('.') && !name.endsWith('.import'))
    .map((name) => [name, { type: TYPES[extname(name)], body: gzipSync(readFileSync(join(OUTPUT, name))) }]),
)

createServer((request, response) => {
  const { pathname } = new URL(request.url, 'http://localhost')
  if (pathname === '/' || pathname === BASE) {
    response.writeHead(302, { location: `${BASE}/` }).end()
    return
  }
  const file = pathname.startsWith(`${BASE}/`)
    ? files.get(pathname.slice(BASE.length + 1) || 'index.html')
    : undefined
  if (!file) {
    response.writeHead(404).end()
    return
  }
  response.writeHead(200, {
    'content-type': file.type ?? 'application/octet-stream',
    'content-encoding': 'gzip',
    'content-length': file.body.length,
    'cache-control': 'no-cache',
  })
  response.end(file.body)
}).listen(port, () => console.log(`http://localhost:${port}${BASE}/`))
