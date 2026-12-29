import { mkdirSync, writeFileSync } from 'node:fs'
import { join, resolve } from 'node:path'
import { pathToFileURL } from 'node:url'

interface Track {
  bpm: number
  melody: number[]
  chords: number[][]
}

const [game, source, rhythm] = process.argv.slice(2)
if (!game || !source) {
  console.error('node tools/music/from_web.mts <game> <path to the web music.ts> [march|calm|swing]')
  process.exit(1)
}

const { TRACKS } = (await import(pathToFileURL(resolve(source)).href)) as { TRACKS: Record<string, Track> }
const snake = (name: string) => name.replace(/[A-Z]/g, (letter) => `_${letter.toLowerCase()}`)
const folder = join(import.meta.dirname, 'tracks')
const tracks = Object.entries(TRACKS).map(
  ([name, { bpm, melody, chords }]) =>
    `  "${snake(name)}": {\n${rhythm ? `    "rhythm": "${rhythm}",\n` : ''}    "bpm": ${bpm},\n    "melody": ${JSON.stringify(melody)},\n    "chords": ${JSON.stringify(chords)}\n  }`,
)
mkdirSync(folder, { recursive: true })
writeFileSync(join(folder, `${game}.json`), `{\n${tracks.join(',\n')}\n}\n`)
