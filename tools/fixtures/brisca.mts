import { createHash } from 'node:crypto'
import { execFileSync } from 'node:child_process'
import { writeFileSync } from 'node:fs'
import { registerHooks } from 'node:module'
import { dirname, join, resolve } from 'node:path'
import { fileURLToPath, pathToFileURL } from 'node:url'

const HERE = dirname(fileURLToPath(import.meta.url))
const SOURCE = resolve(process.argv[2] ?? join(HERE, '../../../brisca'))
const OUTPUT = join(HERE, '../../tests/fixtures/brisca.json')
const GOLPE = 512
registerHooks({
  resolve(specifier, context, next) {
    try {
      return next(specifier, context)
    } catch (error) {
      if (specifier.startsWith('.')) return next(`${specifier}.ts`, context)
      throw error
    }
  },
})
const load = (path: string) => import(pathToFileURL(join(SOURCE, path)).href)

const engine = await load('packages/engine/src/index.ts')
const bots = await load('packages/bots/src/index.ts')
const { SUITS, applyAction, createMatch, legalActions, score, viewFor } = engine

const code = (card: any): number => (SUITS.indexOf(card.suit) << 4) | card.rank

function fingerprint(state: any): string {
  const total = score(state)
  const data = [
    state.dealer,
    code(state.trump),
    state.turn,
    state.hands.map((hand: any[]) => hand.map(code)),
    state.current.map((play: any) => code(play.card)),
    state.tricks.map((trick: any) => [
      trick.plays[0].seat,
      trick.plays.map((play: any) => code(play.card)),
      trick.winner,
    ]),
    state.cantos.map((canto: any) => [
      canto.seat,
      SUITS.indexOf(canto.suit),
      canto.points,
      canto.trick,
      code(canto.card),
    ]),
    state.status === 'matchOver' ? 1 : 0,
    legalActions(state, state.turn).map((action: any) => code(action.card) + (action.golpe ? GOLPE : 0)),
    total.points,
    total.tricks,
    total.monos,
    total.breakdown.map((entry: any) => [entry.aces, entry.threes, entry.cantos, entry.last]),
    total.tiebreak ? 1 : 0,
    total.winners,
  ]
  return createHash('md5').update(JSON.stringify(data)).digest('hex').slice(0, 8)
}

function play(players: number, seed: number, bot: any, withStates: boolean) {
  const rng = bots.createRng(seed)
  let state = createMatch({ players }, seed)
  const states = withStates ? [fingerprint(state)] : []
  const moves: number[] = []
  while (state.status === 'playing') {
    const action = bot.choose(viewFor(state, state.turn), legalActions(state, state.turn), rng)
    moves.push(code(action.card) + (action.golpe ? GOLPE : 0))
    state = applyAction(state, action)
    if (withStates) states.push(fingerprint(state))
  }
  return withStates ? { players, seed, moves, states } : { players, seed, moves }
}

function series(count: number, bot: any, withStates = false) {
  return [3, 4].flatMap((players) =>
    Array.from({ length: count }, (_, index) => play(players, index + 1, bot, withStates)),
  )
}

const commit = execFileSync('git', ['-C', SOURCE, 'rev-parse', 'HEAD'], { encoding: 'utf8' }).trim()
const lines = Object.entries({
  engine: series(200, bots.randomBot, true),
  easy: series(50, bots.easyBot),
  medium: series(20, bots.createMediumBot(undefined, Infinity)),
  hard: series(5, bots.createHardBot(undefined, Infinity)),
}).map(([name, matches]) => `"${name}":[\n${matches.map((match) => JSON.stringify(match)).join(',\n')}\n]`)
writeFileSync(OUTPUT, `{"commit":"${commit}",\n${lines.join(',\n')}\n}\n`)
