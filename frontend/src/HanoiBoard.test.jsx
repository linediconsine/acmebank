import { useState } from 'react'
import { screen, waitFor, within } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import { afterEach, beforeEach, expect, test, vi } from 'vitest'
import HanoiBoard from './HanoiBoard'
import { render, spanish } from './test/render'

const initialGame = {
  disk_count: 3,
  rods: { A: [3, 2, 1], B: [], C: [] },
  move_count: '0',
  complete: false,
}

function GameHarness({ game = initialGame }) {
  const [current, setCurrent] = useState(game)
  return <HanoiBoard game={current} onGameChange={setCurrent} />
}

function addCsrfToken() {
  const meta = document.createElement('meta')
  meta.name = 'csrf-token'
  meta.content = 'test-csrf-token'
  document.head.append(meta)
}

function jsonResponse(body, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { 'Content-Type': 'application/json' },
  })
}

beforeEach(() => addCsrfToken())
afterEach(() => vi.restoreAllMocks())

test('supports keyboard selection, cancellation, and feedback for an empty source', async () => {
  const user = userEvent.setup()
  render(<GameHarness />)

  const start = screen.getByRole('button', { name: /Start, Rod A/ })
  await user.tab()
  expect(screen.getByRole('button', { name: 'Solve' })).toHaveFocus()
  await user.click(start)
  expect(start).toHaveAttribute('aria-pressed', 'true')
  await user.keyboard('{Enter}')
  expect(start).toHaveAttribute('aria-pressed', 'false')

  await user.click(screen.getByRole('button', { name: /Spare, Rod B/ }))
  expect(screen.getByRole('status')).toHaveTextContent('Choose a rod with a disk.')
})

test('submits a move with CSRF protection and displays the authoritative board', async () => {
  const user = userEvent.setup()
  const updated = {
    ...initialGame,
    rods: { A: [3, 2], B: [1], C: [] },
    move_count: '1',
  }
  const fetchMock = vi.fn().mockResolvedValue(jsonResponse(updated))
  vi.stubGlobal('fetch', fetchMock)
  render(<GameHarness />)

  await user.click(screen.getByRole('button', { name: /Start, Rod A/ }))
  await user.click(screen.getByRole('button', { name: /Spare, Rod B/ }))

  await waitFor(() => {
    expect(screen.getByText('1', { selector: '.game-stat strong' })).toBeVisible()
  })
  expect(fetchMock).toHaveBeenCalledWith('/games/api/move/1-to-B', {
    method: 'POST',
    headers: { 'X-CSRF-Token': 'test-csrf-token' },
  })
  expect(screen.getByRole('button', { name: /Spare, Rod B, bottom to top: 1/ })).toBeVisible()
})

test('keeps the board unchanged when the server rejects a move', async () => {
  const user = userEvent.setup()
  vi.stubGlobal('fetch', vi.fn().mockResolvedValue(jsonResponse({ error: 'Invalid move' }, 422)))
  render(<GameHarness />)

  await user.click(screen.getByRole('button', { name: /Start, Rod A/ }))
  await user.click(screen.getByRole('button', { name: /Spare, Rod B/ }))

  expect(await screen.findByRole('status')).toHaveTextContent('Move not valid')
  expect(screen.getByRole('button', { name: /Start, Rod A, bottom to top: 3, 2, 1/ })).toBeEnabled()
  expect(screen.getByRole('button', { name: /Spare, Rod B, bottom to top: empty/ })).toBeEnabled()
})

test('announces rods and invalid moves in Spanish', async () => {
  const user = userEvent.setup()
  vi.stubGlobal('fetch', vi.fn().mockResolvedValue(jsonResponse({ error: 'Invalid move' }, 422)))
  render(<GameHarness />, { messages: spanish })

  await user.click(screen.getByRole('button', { name: /Inicio, varilla A, de abajo hacia arriba: 3, 2, 1/ }))
  await user.click(screen.getByRole('button', { name: /Auxiliar, varilla B, de abajo hacia arriba: vacía/ }))
  expect(await screen.findByRole('status')).toHaveTextContent('Movimiento no válido')
  expect(screen.getByRole('button', { name: 'Resolver' })).toBeVisible()
})

test('uses the solver recommendation to make one move', async () => {
  const user = userEvent.setup()
  const moved = {
    ...initialGame,
    rods: { A: [3, 2], B: [], C: [1] },
    move_count: '1',
  }
  const fetchMock = vi.fn()
    .mockResolvedValueOnce(jsonResponse({
      complete: false,
      next_move: { disk: 1, from: 'A', to: 'C' },
    }))
    .mockResolvedValueOnce(jsonResponse(moved))
  vi.stubGlobal('fetch', fetchMock)
  render(<GameHarness />)

  await user.click(screen.getByRole('button', { name: 'Solve' }))

  expect(await screen.findByText('1', { selector: '.game-stat strong' })).toBeVisible()
  expect(fetchMock).toHaveBeenNthCalledWith(1, '/games/api/solve')
  expect(fetchMock).toHaveBeenNthCalledWith(2, '/games/api/move/1-to-C', expect.any(Object))
})

test('locks the controls and reports expired authentication', async () => {
  const user = userEvent.setup()
  vi.stubGlobal('fetch', vi.fn().mockResolvedValue(new Response(null, { status: 401 })))
  render(<GameHarness />)

  await user.click(screen.getByRole('button', { name: 'Solve' }))

  expect(await screen.findByRole('status')).toHaveTextContent(
    'Session expired. Reload the page to sign in.',
  )
  expect(screen.getByRole('button', { name: 'Solve' })).toBeDisabled()
  expect(screen.getByRole('button', { name: /Start, Rod A/ })).toBeDisabled()
})

test('restarts only after confirmation and replaces the displayed board', async () => {
  const user = userEvent.setup()
  const confirm = vi.spyOn(window, 'confirm')
    .mockReturnValueOnce(false)
    .mockReturnValueOnce(true)
  vi.stubGlobal('fetch', vi.fn().mockResolvedValue(jsonResponse(initialGame)))
  const playedGame = {
    ...initialGame,
    rods: { A: [3], B: [2, 1], C: [] },
    move_count: '2',
  }
  render(<GameHarness game={playedGame} />)

  const restart = screen.getByRole('button', { name: 'Restart Game' })
  await user.click(restart)
  expect(fetch).not.toHaveBeenCalled()
  await user.click(restart)

  expect(await screen.findByRole('status')).toHaveTextContent('Game restarted.')
  expect(screen.getByText('0', { selector: '.game-stat strong' })).toBeVisible()
  expect(confirm).toHaveBeenCalledTimes(2)
})

test('recovers authoritative state when a move response is lost', async () => {
  const user = userEvent.setup()
  const current = {
    ...initialGame,
    rods: { A: [3, 2], B: [1], C: [] },
    move_count: '1',
  }
  vi.stubGlobal('fetch', vi.fn()
    .mockRejectedValueOnce(new TypeError('Failed to fetch'))
    .mockResolvedValueOnce(jsonResponse(current)))
  render(<GameHarness />)

  await user.click(screen.getByRole('button', { name: /Start, Rod A/ }))
  await user.click(screen.getByRole('button', { name: /Spare, Rod B/ }))

  expect(await screen.findByRole('status')).toHaveTextContent(
    'Network error. The move outcome was uncertain; the board has been refreshed.',
  )
  expect(screen.getByRole('button', { name: /Spare, Rod B, bottom to top: 1/ })).toBeVisible()
  expect(screen.getByRole('button', { name: 'Solve' })).toBeEnabled()
})

test('explains missing security configuration instead of submitting a move', async () => {
  const user = userEvent.setup()
  document.head.querySelector('meta[name="csrf-token"]').remove()
  const fetchMock = vi.fn()
  vi.stubGlobal('fetch', fetchMock)
  render(<GameHarness />)

  await user.click(screen.getByRole('button', { name: /Start, Rod A/ }))
  await user.click(screen.getByRole('button', { name: /Spare, Rod B/ }))

  expect(await screen.findByRole('status')).toHaveTextContent(
    'Could not submit the move: missing security token.',
  )
  expect(fetchMock).not.toHaveBeenCalled()
})

test('reports a stale solver recommendation without changing the game', async () => {
  const user = userEvent.setup()
  vi.stubGlobal('fetch', vi.fn().mockResolvedValue(jsonResponse({
    complete: false,
    next_move: { disk: 2, from: 'A', to: 'C' },
  })))
  render(<GameHarness />)

  await user.click(screen.getByRole('button', { name: 'Solve' }))

  expect(await screen.findByRole('status')).toHaveTextContent(
    'The suggested move does not match the board.',
  )
  const summary = screen.getByRole('region', { name: 'Game controls' })
  expect(within(summary).getByText('0')).toBeVisible()
})
