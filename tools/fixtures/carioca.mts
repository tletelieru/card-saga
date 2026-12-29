import { digest, openEngine, save } from './web_engine.mts'

const DISTANCE = 'return contractDistance(hand, view.contract, view.rules, weigh)'
const EXACT = 'return Math.round(contractDistance(hand, view.contract, view.rules, weigh) * 5) / 5'

const { source, engine, bots } = await openEngine('carioca', [
  { file: 'bots/src/analysis.ts', from: DISTANCE, to: EXACT },
])
const {
  DEFAULT_RULES,
  ROUNDS,
  SUITS,
  applyAction,
  contractDistance,
  createDeck,
  createMatch,
  findLayDowns,
  isJoker,
  legalActions,
  matchTotals,
  matchWinners,
  shuffle,
  startNextRound,
  viewFor,
} = engine

const COUNTS = [2, 3, 4, 5]
const STATUS = ['playing', 'roundOver', 'matchOver']
const KINDS = ['trio', 'escala']
const ENDS = ['low', 'high']
const SOURCES = ['deck', 'discard']
const NOBODY = -1
const JOKER = 4
const COSTS = [20, 7, 5]

const code = (card: any): number =>
  isJoker(card) ? (card.copy << 7) | (JOKER << 4) : (card.copy << 7) | (SUITS.indexOf(card.suit) << 4) | card.rank
const codes = (cards: any[]): number[] => cards.map(code)
const planData = (plan: any): unknown[] => [KINDS.indexOf(plan.kind), codes(plan.cards)]

function actionData(action: any): unknown[] {
  if (action.type === 'draw') return [0, SOURCES.indexOf(action.source)]
  if (action.type === 'layDown') return [1, action.melds.map(planData)]
  if (action.type === 'add') return [2, code(action.card), action.meld, ENDS.indexOf(action.end)]
  return [3, code(action.card)]
}

function stateData(state: any, options: any[]): unknown[] {
  return [
    state.dealer,
    STATUS.indexOf(state.status),
    state.turn,
    Number(state.phase === 'play'),
    state.hands.map(codes),
    codes(state.deck),
    codes(state.discard),
    state.melds.map((meld: any) => [KINDS.indexOf(meld.kind), codes(meld.cards), meld.start, meld.owner]),
    state.laidDown.map(Number),
    matchTotals(state),
    options.map(actionData),
  ]
}

function pickOption(options: any[], value: number): number {
  const downs = options.filter((action) => action.type === 'layDown').length
  return Math.floor(value * (downs > 0 ? downs : options.length))
}

function playEngine(players: number, seed: number, steps: number) {
  const rng = bots.createRng(seed)
  let state = createMatch({ players }, seed)
  const moves: number[] = []
  const rounds: string[] = []
  let hashes: string[] = []
  for (;;) {
    const options = legalActions(state, state.turn)
    hashes.push(digest(stateData(state, options)))
    const done = state.status === 'matchOver' || moves.length === steps
    if (state.status !== 'playing' || done) {
      rounds.push(digest(hashes))
      hashes = []
      if (done) return { players, seed, moves, rounds, totals: matchTotals(state), winners: matchWinners(state) }
      state = startNextRound(state)
      continue
    }
    const smart = rng() < 0.9
    const action = smart ? bots.mediumBot.choose(viewFor(state, state.turn), options, rng) : null
    const index = action ? options.indexOf(action) : pickOption(options, rng())
    moves.push(index)
    state = applyAction(state, options[index])
  }
}

function playBots(players: number, seed: number, bot: any) {
  const rng = bots.createRng(seed)
  let state = createMatch({ players }, seed)
  const moves: number[] = []
  while (state.status !== 'matchOver') {
    if (state.status === 'roundOver') state = startNextRound(state)
    const options = legalActions(state, state.turn)
    const action = bot.choose(viewFor(state, state.turn), options, rng)
    moves.push(options.indexOf(action))
    state = applyAction(state, action)
  }
  return { players, seed, moves }
}

function solveHands(count: number) {
  let seed = 11
  return Array.from({ length: count }, (_, index) => {
    const mixed = shuffle(createDeck(), seed)
    seed = mixed.rng
    const round = index % ROUNDS.length
    const near = index % 3 > 0
    const pool = near
      ? mixed.items.filter((card: any) => isJoker(card) || card.rank < 7 || card.suit === 'hearts')
      : mixed.items
    const hand = pool.slice(0, 12 + (index % 2))
    const live = Array.from({ length: 52 }, (_, slot) => (slot * 7 + index * 5 + (slot >> 3)) % 3)
    const weigh = (rank: number, suit: string) => COSTS[live[(rank - 1) * SUITS.length + SUITS.indexOf(suit)]]
    return [
      round,
      codes(hand),
      contractDistance(hand, ROUNDS[round], DEFAULT_RULES),
      live,
      contractDistance(hand, ROUNDS[round], DEFAULT_RULES, weigh),
      findLayDowns(hand, ROUNDS[round], DEFAULT_RULES).map((plans: any[]) => plans.map(planData)),
    ]
  })
}

const series = (counts: number[], count: number, play: (players: number, seed: number) => unknown) =>
  counts.flatMap((players) => Array.from({ length: count }, (_, index) => play(players, index + 1)))

const { easy, medium, hard } = bots.BOTS

save('carioca', source, {
  hands: solveHands(1500),
  engine: series(COUNTS, 5, (players, seed) => playEngine(players, seed, 3000)),
  easy: series([2, 5], 1, (players, seed) => playBots(players, seed, easy)),
  medium: series([3, 4], 2, (players, seed) => playBots(players, seed, medium)),
  hard: series([2, 4], 2, (players, seed) => playBots(players, seed, hard)),
})
