import { digest, openEngine, save } from './web_engine.mts'

const { source, engine, bots } = await openEngine('tele')
const {
  SUITS,
  applyAction,
  bestPartition,
  coverOptions,
  createDeck,
  createMatch,
  distance,
  legalActions,
  matchTotals,
  shuffle,
  startNextRound,
  viewFor,
  wildSpec,
} = engine

const COUNTS = [2, 3, 4, 5, 6]
const STATUS = ['playing', 'roundOver', 'matchOver']
const SOURCES = ['deck', 'discard', 'trump', 'mirror']
const NOBODY = -1

const code = (card: any): number => (card.copy << 7) | (SUITS.indexOf(card.suit) << 4) | card.rank
const codes = (cards: any[]): number[] => cards.map(code)
const optional = (card: any): number => (card ? code(card) : NOBODY)

function actionData(action: any): number[] {
  if (action.type === 'draw') return [0, SOURCES.indexOf(action.source)]
  return action.type === 'goOut' ? [1, code(action.cover)] : [2, code(action.card)]
}

function stateData(state: any, options: any[]): unknown[] {
  const { round } = state
  return [
    round.dealer,
    STATUS.indexOf(state.status),
    round.turn,
    round.hands.map(codes),
    codes(round.stock),
    codes(round.discards),
    code(round.trump),
    Number(round.trumpOnTable),
    optional(round.mirrorOnTrump),
    round.mirrorOffer ?? NOBODY,
    round.draws,
    matchTotals(state),
    options.map(actionData),
  ]
}

function pickOption(options: any[], value: number): number {
  const outs = options.filter((action) => action.type === 'goOut').length
  return Math.floor(value * (outs > 0 ? outs : options.length))
}

function playEngine(players: number, seed: number, steps: number) {
  const rng = bots.createRng(seed)
  let state = createMatch({ players }, seed)
  const moves: number[] = []
  const rounds: string[] = []
  let hashes: string[] = []
  for (;;) {
    const options = legalActions(state, state.round.turn)
    hashes.push(digest(stateData(state, options)))
    const done = state.status === 'matchOver' || moves.length === steps
    if (state.status !== 'playing' || done) {
      rounds.push(digest(hashes))
      hashes = []
      if (done) return { players, seed, moves, rounds, totals: matchTotals(state), winner: state.winner ?? NOBODY }
      state = startNextRound(state)
      continue
    }
    const smart = state.round.phase === 'discard' && rng() < 0.9
    const action = smart ? bots.easyBot.choose(viewFor(state, state.round.turn), options, rng) : null
    const index = action ? options.indexOf(action) : pickOption(options, rng())
    moves.push(index)
    state = applyAction(state, options[index])
  }
}

function playBots(players: number, seed: number, seats: any[], rounds: number) {
  const rng = bots.createRng(seed)
  let state = createMatch({ players }, seed)
  const moves: number[] = []
  for (;;) {
    const seat = state.round.turn
    const options = legalActions(state, seat)
    const action = seats[seat % seats.length].choose(viewFor(state, seat), options, rng)
    moves.push(options.indexOf(action))
    state = applyAction(state, action)
    if (state.status === 'playing') continue
    if (state.status === 'matchOver' || state.roundIndex + 1 === rounds) return { players, seed, moves }
    state = startNextRound(state)
  }
}

function solveHands(count: number) {
  let seed = 7
  return Array.from({ length: count }, (_, index) => {
    const mixed = shuffle(createDeck(), seed)
    seed = mixed.rng
    const trump = mixed.items[0]
    const spec = wildSpec(trump)
    const size = 12 + (index % 2)
    const near = index % 4 > 1
    const pool = near ? mixed.items.slice(1).filter((card: any) => card.rank < 6 || card.suit === 'hearts') : mixed.items.slice(1)
    const hand = pool.slice(0, size)
    return [
      code(trump),
      codes(hand),
      distance(hand, spec),
      bestPartition(hand, spec).points,
      codes(coverOptions(hand, spec)),
    ]
  })
}

const series = (counts: number[], count: number, play: (players: number, seed: number) => unknown) =>
  counts.flatMap((players) => Array.from({ length: count }, (_, index) => play(players, index + 1)))

const { easy, medium, hard } = bots.BOTS

save('tele', source, {
  hands: solveHands(1000),
  engine: series(COUNTS, 6, (players, seed) => playEngine(players, seed, 800)),
  easy: series(COUNTS, 2, (players, seed) => playBots(players, seed, [easy], 4)),
  medium: series([3, 6], 2, (players, seed) => playBots(players, seed, [medium], 2)),
  hard: series([2, 4], 2, (players, seed) => playBots(players, seed, [hard], 2)),
})
