import { spawnSync } from 'node:child_process'
import { mkdirSync, readFileSync, readdirSync } from 'node:fs'
import { join } from 'node:path'

const HERE = import.meta.dirname
const OUTPUT = join(HERE, '../../assets/audio')
const RATE = 44100
const MUSIC_GAIN = 2
const EFFECT_GAIN = 4
const TAIL_SECONDS = 0.05

const RHYTHMS = {
  march: { steps: 16, bassEvery: 4, strumEvery: 2, strumOn: 1, melody: 1.8, bass: 1.4, bassVolume: 0.16 },
  calm: { steps: 16, bassEvery: 8, strumEvery: 2, strumOn: 1, melody: 1.8, bass: 3.6, bassVolume: 0.14 },
  swing: { steps: 12, bassEvery: 6, strumEvery: 3, strumOn: 2, melody: 1.6, bass: 2.6, bassVolume: 0.14 },
}

const hertzOf = (midi) => 440 * 2 ** ((midi - 69) / 12)
const read = (path) => JSON.parse(readFileSync(path, 'utf8'))

function harmonics(wave, hertz) {
  const parts = []
  for (let n = 1; n * hertz < RATE / 2 && n < 64; n += 2) {
    const level = wave === 'square' ? 4 / (Math.PI * n) : (8 / (Math.PI * n) ** 2) * (n % 4 === 1 ? 1 : -1)
    parts.push([n, level])
  }
  return parts
}

function addTone(buffer, { hertz, start, length, wave, volume, floor }) {
  const first = Math.round(start * RATE)
  const count = Math.round(length * RATE)
  const parts = harmonics(wave, hertz)
  for (let i = 0; i < count; i += 1) {
    const time = i / RATE
    const gain = volume * (floor / volume) ** (time / length)
    let value = 0
    for (const [n, level] of parts) value += level * Math.sin(2 * Math.PI * n * hertz * time)
    buffer[(first + i) % buffer.length] += value * gain
  }
}

function renderTrack({ bpm, melody, chords, rhythm = 'march' }) {
  const style = RHYTHMS[rhythm]
  const step = 60 / bpm / 2
  const steps = style.steps * chords.length
  const buffer = new Float32Array(Math.round(steps * step * RATE))
  const add = (note, index, length, wave, volume) =>
    addTone(buffer, { hertz: hertzOf(note), start: index * step, length, wave, volume, floor: 0.001 })
  for (let index = 0; index < steps; index += 1) {
    const note = melody[index % melody.length]
    if (note) add(note, index, step * style.melody, 'square', 0.035)
    const chord = chords[Math.floor(index / style.steps)]
    const inChord = index % style.steps
    if (inChord % style.bassEvery === 0) {
      add(chord[0], index, step * style.bass, 'triangle', style.bassVolume)
    }
    if (inChord % style.strumEvery === style.strumOn) {
      add(chord[1 + (Math.floor(inChord / style.strumEvery) % 3)], index, step, 'triangle', 0.05)
    }
  }
  return buffer.map((value) => value * MUSIC_GAIN)
}

function renderSweep({ from, to, length, volume }) {
  const buffer = new Float32Array(Math.round((length + TAIL_SECONDS) * RATE))
  let phase = 0
  for (let i = 0; i < length * RATE; i += 1) {
    const time = i / RATE / length
    const hertz = from + (to - from) * time
    phase += hertz / RATE
    let value = 0
    for (let n = 1; n * hertz < RATE / 2 && n < 40; n += 1) value += Math.sin(2 * Math.PI * n * phase) / n
    buffer[i] = value * (2 / Math.PI) * volume * (0.0001 / volume) ** time * EFFECT_GAIN
  }
  return buffer
}

function renderEffect({ hertz, notes, step, length, wave, volume }) {
  const tones = hertz ?? notes.map(hertzOf)
  const seconds = step * (tones.length - 1) + length + TAIL_SECONDS
  const buffer = new Float32Array(Math.round(seconds * RATE))
  tones.forEach((tone, index) =>
    addTone(buffer, { hertz: tone, start: index * step, length, wave, volume, floor: 0.0001 }),
  )
  return buffer.map((value) => value * EFFECT_GAIN)
}

function save(buffer, path) {
  const result = spawnSync(
    'ffmpeg',
    ['-v', 'error', '-y', '-f', 'f32le', '-ar', String(RATE), '-ac', '1', '-i', '-', '-c:a', 'libvorbis',
      '-q:a', '4', '-map_metadata', '-1', '-fflags', '+bitexact', '-flags:a', '+bitexact', path],
    { input: Buffer.from(buffer.buffer), stdio: ['pipe', 'inherit', 'inherit'] },
  )
  if (result.status !== 0) throw new Error(`ffmpeg failed: ${path}`)
  const peak = buffer.reduce((max, value) => Math.max(max, Math.abs(value)), 0)
  console.log(`${path.slice(OUTPUT.length + 1)} ${(buffer.length / RATE).toFixed(3)} s, peak ${peak.toFixed(2)}`)
}

const only = process.argv[2]
for (const file of readdirSync(join(HERE, 'tracks'))) {
  const game = file.replace('.json', '')
  if (only && only !== game) continue
  mkdirSync(join(OUTPUT, 'music', game), { recursive: true })
  for (const [name, track] of Object.entries(read(join(HERE, 'tracks', file)))) {
    save(renderTrack(track), join(OUTPUT, 'music', game, `${name}.ogg`))
  }
}
if (!only || only === 'effects') {
  mkdirSync(join(OUTPUT, 'sfx'), { recursive: true })
  for (const [name, effect] of Object.entries(read(join(HERE, 'effects.json')))) {
    save(effect.from ? renderSweep(effect) : renderEffect(effect), join(OUTPUT, 'sfx', `${name}.ogg`))
  }
}
