import { digest, openEngine, save } from './web_engine.mts'

const { source, engine, bots } = await openEngine('uno')
const { COLORS, applyAction, createMatch, legalActions, matchTotals, matchWinners, startNextRound, viewFor } = engine

const COUNTS = [2, 3, 4, 5, 6]
const STATUS = ['playing', 'roundOver', 'matchOver']
const TYPES = ['play', 'draw', 'pass', 'uno', 'catch', 'choose']
const RANKS: Record<string, number> = { skip: 10, reverse: 11, draw2: 12, wild: 13, draw4: 14 }
const RULES = [
  { stacking: true, drawToPlay: false },
  { stacking: false, drawToPlay: false },
  { stacking: true, drawToPlay: true },
  { stacking: false, drawToPlay: true },
]
const NOBODY = -1
const WILD = 4

const code = (card: any): number =>
  (card.copy << 7) | ((card.kind === 'wild' ? WILD : COLORS.indexOf(card.color)) << 4) | (RANKS[card.face] ?? card.face)
const codes = (cards: any[]): number[] => cards.map(code)

const actionData = (action: any): unknown[] => [
  TYPES.indexOf(action.type),
  action.card ? code(action.card) : NOBODY,
  action.color ? COLORS.indexOf(action.color) : NOBODY,
]

function stateData(state: any, options: any[]): unknown[] {
  const { round } = state
  return [
    state.dealer,
    STATUS.indexOf(state.status),
    round.turn,
    round.direction,
    round.hands.map(codes),
    codes(round.deck),
    codes(round.discard),
    COLORS.indexOf(round.color),
    Number(round.phase === 'choose'),
    round.pending,
    round.called ?? NOBODY,
    round.exposed ?? NOBODY,
    round.passes,
    matchTotals(state),
    options.map(actionData),
  ]
}

function playEngine(players: number, seed: number) {
  const rng = bots.createRng(seed)
  const target = seed % 2 === 0 ? 200 : 500
  const rules = RULES[seed % RULES.length]
  let state = createMatch({ players, target, rules }, seed)
  const moves: number[][] = []
  const rounds: string[] = []
  let hashes: string[] = []
  for (;;) {
    const exposed = state.round.exposed
    const outside = exposed !== null && rng() < 0.3
    const seat = outside ? Math.floor(rng() * players) : state.round.turn
    const options = legalActions(state, seat)
    hashes.push(digest([seat, ...stateData(state, options)]))
    if (state.status !== 'playing') {
      rounds.push(digest(hashes))
      hashes = []
      if (state.status === 'matchOver')
        return {
          players,
          seed,
          target,
          rules: [rules.stacking, rules.drawToPlay].map(Number),
          moves,
          rounds,
          totals: matchTotals(state),
          winners: matchWinners(state),
        }
      state = startNextRound(state)
      moves.push([])
      continue
    }
    const index =
      seat === state.round.turn && rng() < 0.8
        ? options.indexOf(bots.mediumBot.choose(viewFor(state, seat), options, rng))
        : Math.floor(rng() * options.length)
    moves.push([seat, index])
    state = applyAction(state, options[index])
  }
}

function playBots(players: number, seed: number, bot: any) {
  const rng = bots.createRng(seed)
  let state = createMatch({ players }, seed)
  const moves: number[] = []
  while (state.status !== 'matchOver') {
    if (state.status === 'roundOver') state = startNextRound(state)
    const options = legalActions(state, state.round.turn)
    const action = bot.choose(viewFor(state, state.round.turn), options, rng)
    moves.push(options.indexOf(action))
    state = applyAction(state, action)
  }
  return { players, seed, moves }
}

const series = (count: number, play: (players: number, seed: number) => unknown) =>
  COUNTS.flatMap((players) => Array.from({ length: count }, (_, index) => play(players, index + 1)))

const { easy, medium, hard } = bots.BOTS

save('one', source, {
  engine: series(8, playEngine),
  easy: series(4, (players, seed) => playBots(players, seed, easy)),
  medium: series(4, (players, seed) => playBots(players, seed, medium)),
  hard: series(4, (players, seed) => playBots(players, seed, hard)),
})
