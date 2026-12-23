import { test, expect } from '@playwright/test'
import { newPlayer } from './players'

const initialBoard = {
  disk_count: 3,
  rods: { A: [3, 2, 1], B: [], C: [] },
  move_count: '0',
  complete: false,
  round: 1,
  points_earned: null,
  total_score: '0',
}

async function registerAndLogin(request) {
  const credentials = newPlayer('playwright')
  const registration = await request.post('/games/api/register', { data: credentials })
  expect(registration.status()).toBe(201)
  expect(await registration.json()).toMatchObject({ email: credentials.email, nickname: credentials.nickname })

  const login = await request.post('/games/api/login', { data: credentials })
  expect(login.status()).toBe(200)
  const body = await login.json()
  expect(body.token).toEqual(expect.any(String))
  expect(body.expires_in).toBe(1800)
  return { Authorization: `Bearer ${body.token}` }
}

async function move(request, headers, disk, rod, count) {
  const response = await request.post(`/games/api/move/${disk}-to-${rod}`, { headers })
  expect(response.status()).toBe(200)
  const board = await response.json()
  expect(board.move_count).toBe(String(count))
  return board
}

async function solveGame(request, headers, board) {
  let count = Number(board.move_count)

  for (let attempts = 0; attempts < 20; attempts++) {
    const response = await request.get('/games/api/solve', { headers })
    expect(response.status()).toBe(200)
    const result = await response.json()
    if (result.complete) {
      expect(result.next_move).toBeNull()
      return board
    }

    expect(board.complete).toBe(false)
    expect(result.next_move).toEqual({
      disk: expect.any(Number),
      from: expect.stringMatching(/^[ABC]$/),
      to: expect.stringMatching(/^[ABC]$/),
    })
    const { disk, from, to } = result.next_move
    expect(board.rods[from].at(-1)).toBe(disk)
    const before = await request.get('/games/api/now', { headers })
    expect(before.status()).toBe(200)
    expect(await before.json()).toEqual(board)
    board = await move(request, headers, disk, to, (count += 5))
    expect(board.rods[to].at(-1)).toBe(disk)
  }

  throw new Error('Solver did not complete the game within 20 moves')
}

async function expectSolved(request, headers, board, expected) {
  expect(board).toEqual({ ...expected, complete: true })

  const current = await request.get('/games/api/now', { headers })
  expect(current.status()).toBe(200)
  expect(await current.json()).toEqual(board)

  const solution = await request.get('/games/api/solve', { headers })
  expect(solution.status()).toBe(200)
  expect(await solution.json()).toEqual({ complete: true, next_move: null })
}

test('protected API endpoints reject missing and invalid authorization', async ({ request }) => {
  const loginPage = await request.get('/games/login')
  const csrf = (await loginPage.text()).match(/<meta name="csrf-token" content="([^"]+)"/)[1]
  const endpoints = [
    ['post', '/games/api/newGame'],
    ['post', '/games/api/move/1-to-B'],
    ['get', '/games/api/now'],
    ['get', '/games/api/solve'],
  ]

  for (const [method, path] of endpoints) {
    for (const headers of [{ 'X-CSRF-Token': csrf }, { Authorization: 'Bearer invalid' }]) {
      const response = await request[method](path, { headers })
      expect(response.status(), `${method.toUpperCase()} ${path}`).toBe(401)
      expect(await response.json()).toEqual({ error: 'Unauthorized' })
    }
  }
})

test('register, log in, play and solve both game scenarios', async ({ request }) => {
  const headers = await registerAndLogin(request)

  for (const [method, path] of [['post', '/games/api/move/1-to-B'], ['get', '/games/api/solve']]) {
    const response = await request[method](path, { headers })
    expect(response.status()).toBe(404)
    expect(await response.json()).toEqual({ error: 'Game not found' })
  }

  const current = await request.get('/games/api/now', { headers })
  expect(current.status()).toBe(200)
  expect(await current.json()).toEqual(initialBoard)

  const invalidGame = await request.post('/games/api/newGame', { headers, data: { disks: 4 } })
  expect(invalidGame.status()).toBe(422)
  expect(await invalidGame.json()).toEqual({ error: 'New games do not accept parameters' })
  const malformedMove = await request.post('/games/api/move/not-a-move', { headers })
  expect(malformedMove.status()).toBe(422)
  expect(await malformedMove.json()).toEqual({ error: 'Invalid move' })
  const unchangedInitial = await request.get('/games/api/now', { headers })
  expect(unchangedInitial.status()).toBe(200)
  expect(await unchangedInitial.json()).toEqual(initialBoard)

  let board = await move(request, headers, 1, 'B', 1)
  expect(board.rods).toEqual({ A: [3, 2], B: [1], C: [] })
  board = await move(request, headers, 2, 'C', 2)
  expect(board.rods).toEqual({ A: [3], B: [1], C: [2] })
  await test.step('solve the first game and verify its saved result', async () => {
    const solved = await solveGame(request, headers, board)
    // Two manual moves, then seven solver moves at five each: floor(110 × 7 / 37).
    await expectSolved(request, headers, solved, {
      ...initialBoard, rods: { A: [], B: [], C: [3, 2, 1] }, move_count: '37', points_earned: 20, total_score: '20',
    })
  })

  const restart = await request.post('/games/api/newGame', { headers })
  expect(restart.status()).toBe(409)
  const fourDisks = { ...initialBoard, disk_count: 4, rods: { A: [4, 3, 2, 1], B: [], C: [] }, round: 2, total_score: '20' }
  for (let attempt = 0; attempt < 2; attempt++) {
    const next = await request.post('/games/api/continue/1', { headers })
    expect(next.status()).toBe(200)
    expect(await next.json()).toEqual(fourDisks)
  }

  board = await move(request, headers, 1, 'C', 1)
  expect(board.rods).toEqual({ A: [4, 3, 2], B: [], C: [1] })
  board = await move(request, headers, 2, 'B', 2)
  expect(board.rods).toEqual({ A: [4, 3], B: [2], C: [1] })

  const illegalMove = await request.post('/games/api/move/3-to-B', { headers })
  expect(illegalMove.status()).toBe(422)
  expect(await illegalMove.json()).toEqual({ error: 'Invalid move' })
  const unchanged = await request.get('/games/api/now', { headers })
  expect(unchanged.status()).toBe(200)
  expect(await unchanged.json()).toEqual(board)
  await test.step('solve the next level and add its points', async () => {
    const solved = await solveGame(request, headers, board)
    // Two manual moves, then fifteen solver moves at five each: floor(110 × 15 / 77).
    await expectSolved(request, headers, solved, {
      ...fourDisks, rods: { A: [], B: [], C: [4, 3, 2, 1] }, move_count: '77', points_earned: 21, total_score: '41',
    })
  })

  const leaderboard = await request.get('/games/api/leaderboard', { headers })
  expect(leaderboard.status()).toBe(200)
  expect((await leaderboard.json()).entries.length).toBeGreaterThan(0)
})

test('users can only access their own games', async ({ request }) => {
  const first = await registerAndLogin(request)
  const second = await registerAndLogin(request)
  const firstInitial = await request.get('/games/api/now', { headers: first })
  expect(firstInitial.status()).toBe(200)
  expect(await firstInitial.json()).toEqual(initialBoard)
  const firstBoard = await move(request, first, 1, 'B', 1)

  const secondCurrent = await request.get('/games/api/now', { headers: second })
  expect(secondCurrent.status()).toBe(200)
  expect(await secondCurrent.json()).toEqual(initialBoard)
  const firstCurrent = await request.get('/games/api/now', { headers: first })
  expect(firstCurrent.status()).toBe(200)
  expect(await firstCurrent.json()).toEqual(firstBoard)
})

test('health endpoint is public', async ({ request }) => {
  const response = await request.get('/games/health')
  expect(response.status()).toBe(200)
})

test('registration rejects invalid and duplicate credentials', async ({ request }) => {
  const invalid = await request.post('/games/api/register', {
    data: { email: 'not-an-email', password: 'short', nickname: 'x' },
  })
  expect(invalid.status()).toBe(422)

  const credentials = newPlayer('playwright')
  const registration = await request.post('/games/api/register', { data: credentials })
  expect(registration.status()).toBe(201)
  const duplicate = await request.post('/games/api/register', { data: credentials })
  expect(duplicate.status()).toBe(422)
})

test('login rejects invalid credentials', async ({ request }) => {
  const response = await request.post('/games/api/login', {
    data: { email: 'missing@example.test', password: 'incorrect password' },
  })
  expect(response.status()).toBe(401)
  expect(await response.json()).toEqual({ error: 'Invalid email or password' })
})
