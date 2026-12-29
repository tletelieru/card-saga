import { digest, openEngine, save } from './web_engine.mts'

const { source, engine, bots } = await openEngine('7-de-trebol')
const { SUITS, applyAction, createMatch, legalActions, matchTotals, matchWinners, scoreGame, startNextGame, viewFor } =
  engine

const COUNTS = [3, 4]
const STATUS = ['playing', 'gameOver', 'matchOver']
const PASS = -1

const code = (card: any): number => (SUITS.indexOf(card.suit) << 4) | (card.rank === 14 ? 1 : card.rank)
const codes = (cards: any[]): number[] => cards.map(code)
const position = (rank: number): number => (rank === 14 ? 0 : rank - 1)

function boardData(game: any): number[][] {
  const ends = (end: 'low' | 'high') =>
    SUITS.map((suit: string) => (game.board?.[suit] ? position(game.board[suit][end]) : -1))
  return [ends('low'), ends('high')]
}

function stateData(state: any, options: any[]): unknown[] {
  const { game } = state
  const last = game.tricks?.at(-1)
  return [
    state.dealer,
    STATUS.indexOf(state.status),
    game.turn,
    game.hands.map(codes),
    (game.current ?? []).map((play: any) => code(play.card)),
    last ? [last.plays[0].seat, last.plays.map((play: any) => code(play.card)), last.winner] : [],
    boardData(game),
    (game.moves ?? []).slice(-1).map((move: any) => [move.seat, move.card ? code(move.card) : PASS]),
    scoreGame(state).points,
    options.map((action) => (action.type === 'pass' ? PASS : code(action.card))),
  ]
}

function playEngine(players: number, seed: number) {
  const rng = bots.createRng(seed)
  let state = createMatch({ players }, seed)
  const moves: number[] = []
  const rounds: string[] = []
  let hashes: string[] = []
  for (;;) {
    const options = legalActions(state, state.game.turn)
    hashes.push(digest(stateData(state, options)))
    if (state.status !== 'playing') {
      rounds.push(digest(hashes))
      hashes = []
      if (state.status === 'matchOver') {
        return { players, seed, moves, rounds, totals: matchTotals(state), winners: matchWinners(state) }
      }
      state = startNextGame(state)
      continue
    }
    const index = Math.floor(rng() * options.length)
    moves.push(index)
    state = applyAction(state, options[index])
  }
}

function playBots(players: number, seed: number, seats: any[], games: number) {
  const rng = bots.createRng(seed)
  let state = createMatch({ players }, seed)
  const moves: number[] = []
  for (;;) {
    const seat = state.game.turn
    const options = legalActions(state, seat)
    const action = seats[Math.min(seat, 1)].choose(viewFor(state, seat), options, rng)
    moves.push(options.indexOf(action))
    state = applyAction(state, action)
    if (state.status === 'playing') continue
    if (state.status === 'matchOver' || state.gameIndex + 1 === games) return { players, seed, moves }
    state = startNextGame(state)
  }
}

const series = (count: number, play: (players: number, seed: number) => unknown) =>
  COUNTS.flatMap((players) => Array.from({ length: count }, (_, index) => play(players, index + 1)))

const { easy, medium, hard } = bots.BOTS

save('trebol', source, {
  engine: series(100, playEngine),
  easy: series(20, (players, seed) => playBots(players, seed, [easy, easy], 6)),
  hard: series(1, (players, seed) => playBots(players, seed, [medium, hard], 6)),
})
