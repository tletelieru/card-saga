import { spawnSync } from 'node:child_process'
import { existsSync, mkdirSync } from 'node:fs'
import { dirname, join } from 'node:path'
import { fileURLToPath } from 'node:url'

export const ROOT = dirname(dirname(fileURLToPath(import.meta.url)))
const WINDOWS = join(process.env.LOCALAPPDATA ?? '', 'Programs/Godot/Godot_v4.8-stable_win64_console.exe')
export const GODOT = process.env.GODOT_BIN ?? (existsSync(WINDOWS) ? WINDOWS : 'godot')

export function godot(args, options = {}) {
  return spawnSync(GODOT, ['--headless', '--path', ROOT, ...args], { stdio: 'inherit', ...options })
}

const TASKS = {
  import: () => godot(['--import']),
  android: () => {
    mkdirSync(join(ROOT, 'build', 'android'), { recursive: true })
    const template = existsSync(join(ROOT, 'android', 'build')) ? [] : ['--install-android-build-template']
    return godot([...template, '--export-debug', 'Android', 'build/android/card-saga.apk'])
  },
  test: (path = 'res://tests') =>
    godot(['-s', 'res://addons/gdUnit4/bin/GdUnitCmdTool.gd', '-c', '-a', path]),
}

const [task, ...rest] = process.argv.slice(2)
if (TASKS[task]) process.exit(TASKS[task](...rest).status ?? 1)
