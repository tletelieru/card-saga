import { digest, openEngine, save } from './web_engine.mts'

const { source, engine, bots } = await openEngine('escoba')
const { SUITS, applyAction, createMatch, legalActions, matchWinners, score, startNextRound, turnActions, viewFor } = engine

const COUNTS = [2, 3, 4]
const STATUS = ['playing', 'roundOver', 'matchOver']
const KINDS = ['play', 'realHand', 'realTable', 'soplar', 'deal', 'leftover']

const code = (card: any): number => (SUITS.indexOf(card.suit) << 4) | card.rank
const codes = (cards: any[]): number[] => cards.map(code)

function actionData(action: any): unknown[] {
  if (action.type === 'play') return [0, action.seat, code(action.card), codes(action.capture)]
  if (action.type === 'soplar') return [3, action.seat, codes(action.cards)]
  return [KINDS.indexOf(action.type), action.seat]
}

function moveData(move: any): unknown[] {
  const kind = KINDS.indexOf(move.type)
  if (move.type === 'deal') return [kind, move.deal]
  if (move.type === 'play') return [kind, move.seat, code(move.card), codes(move.captured), move.escoba ? 1 : 0]
  if (move.type === 'soplar') return [kind, move.seat, move.from, codes(move.cards)]
  return [kind, move.seat, codes(move.cards)]
}

function stateData(state: any, options: any[]): unknown[] {
  const { round } = state
  return [
    state.dealer,
    STATUS.indexOf(state.status),
    round.turn,
    round.deck.length,
    round.hands.map(codes),
    codes(round.table),
    round.piles.map((pile: any) => [
      codes(pile.cards),
      codes(pile.escobas),
      pile.realHand.map(codes),
      pile.realTable.map(codes),
    ]),
    round.realTableOpen ? 1 : 0,
    round.fresh.map(Number),
    round.lastCapturer ?? -1,
    round.soplada ? [round.soplada.seat, code(round.soplada.card)] : [],
    moveData(round.moves.at(-1)),
    options.map(actionData),
  ]
}

function endData(state: any): unknown[] {
  return [
    state.results.map((result: any) => [
      result.points,
      result.breakdown.map((part: any) => [
        part.escobas, part.realHand, part.realTable, part.cards, part.oros, part.velo, part.primera,
      ]),
    ]),
    score(state).totals,
    matchWinners(state),
  ]
}

function everyOption(state: any): any[] {
  return Array.from({ length: state.players }, (_, seat) => legalActions(state, seat)).flat()
}

function playEngine(players: number, seed: number) {
  const rng = bots.createRng(seed)
  let state = createMatch({ players }, seed)
  const moves: number[] = []
  const rounds: string[] = []
  let hashes: string[] = []
  for (;;) {
    const options = everyOption(state)
    hashes.push(digest(stateData(state, options)))
    if (state.status !== 'playing') {
      rounds.push(digest([hashes, endData(state)]))
      hashes = []
      if (state.status === 'matchOver') return { players, seed, moves, rounds }
      state = startNextRound(state)
      continue
    }
    const index = Math.floor(rng() * options.length)
    moves.push(index)
    state = applyAction(state, options[index])
  }
}

function playBot(players: number, seed: number, bot: any, rounds: number) {
  const rng = bots.createRng(seed)
  let state = createMatch({ players }, seed)
  const moves: number[] = []
  while (rounds > 0) {
    const options = turnActions(state, state.round.turn)
    const action = bot.choose(viewFor(state, state.round.turn), options, rng)
    moves.push(options.indexOf(action))
    state = applyAction(state, action)
    if (state.status === 'playing') continue
    rounds -= 1
    if (state.status === 'matchOver') break
    state = startNextRound(state)
  }
  return { players, seed, moves }
}

const series = (count: number, play: (players: number, seed: number) => unknown) =>
  COUNTS.flatMap((players) => Array.from({ length: count }, (_, index) => play(players, index + 1)))

save('escoba', source, {
  engine: series(60, playEngine),
  easy: series(20, (players, seed) => playBot(players, seed, bots.easyBot, 3)),
  medium: series(20, (players, seed) => playBot(players, seed, bots.mediumBot, 3)),
  hard: series(3, (players, seed) => playBot(players, seed, bots.hardBot, 1)),
})
