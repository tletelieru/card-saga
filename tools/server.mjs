import { spawnSync } from 'node:child_process'
import { existsSync, mkdirSync, writeFileSync } from 'node:fs'
import { join } from 'node:path'
import { ROOT, godot } from './godot.mjs'

const COMPOSE = join(ROOT, 'server', 'compose.yaml')
const KEYS = ['CARD_SAGA_USER', 'CARD_SAGA_PASSWORD']
const HEALTH = 'http://127.0.0.1:47790/health'

function fail(message) {
  console.error(message)
  process.exit(1)
}

function docker(...args) {
  return spawnSync('docker', ['compose', '-f', COMPOSE, ...args], {
    stdio: 'inherit',
    env: { CARD_SAGA_USER: '-', CARD_SAGA_PASSWORD: '-', ...process.env },
  }).status
}

function build() {
  for (const folder of ['server', 'web']) mkdirSync(join(ROOT, 'build', folder), { recursive: true })
  writeFileSync(join(ROOT, 'build', '.gdignore'), '')
  godot(['--import'])
  const targets = [
    ['Server', 'server/card-saga.x86_64'],
    ['Web', 'web/index.html'],
  ]
  for (const [preset, path] of targets) {
    if (godot(['--export-release', preset, `build/${path}`]).status !== 0) fail(`Export failed: ${preset}`)
  }
}

async function up() {
  const missing = KEYS.filter((key) => !process.env[key])
  if (missing.length) fail(`Missing: ${missing.join(', ')}`)
  if (!process.argv.includes('--no-export')) build()
  if (!existsSync(join(ROOT, 'build', 'server', 'card-saga.x86_64'))) fail('Missing server build')
  if (docker('up', '-d', '--build') !== 0) fail('Docker failed')
  for (let attempt = 0; attempt < 30; attempt += 1) {
    const answer = await fetch(HEALTH).catch(() => undefined)
    if (answer?.ok) {
      console.log(await answer.text())
      return
    }
    await new Promise((resolve) => setTimeout(resolve, 500))
  }
  fail('The server does not answer')
}

const TASKS = {
  build,
  up,
  down: () => docker('down'),
  logs: () => docker('logs', '--tail', '50', 'game'),
  health: async () => console.log(await (await fetch(HEALTH)).text()),
}

const task = TASKS[process.argv[2]]
if (!task) fail(`Use: ${Object.keys(TASKS).join(', ')}`)
await task()
