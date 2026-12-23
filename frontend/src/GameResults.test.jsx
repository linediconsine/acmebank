import { useState } from 'react'
import { screen, waitFor, within } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import { beforeEach, expect, test, vi } from 'vitest'
import HanoiBoard from './HanoiBoard'
import Leaderboard from './Leaderboard'
import { render, spanish } from './test/render'

const wonGame = {
  disk_count: 3,
  rods: { A: [], B: [], C: [3, 2, 1] },
  move_count: '7',
  complete: true,
  round: 1,
  points_earned: 110,
  total_score: '18446744073709551615',
}

const nextGame = {
  ...wonGame,
  disk_count: 4,
  rods: { A: [4, 3, 1], B: [2], C: [] },
  move_count: '0',
  complete: false,
  round: 2,
  points_earned: null,
}

const leaderboardPage = (page, totalPages, entries) => ({ page, total_pages: totalPages, entries })
const ana = { rank: 1, nickname: '<b>Ana</b>', total_score: '220' }

function jsonResponse(body, status = 200) {
  return new Response(JSON.stringify(body), { status, headers: { 'Content-Type': 'application/json' } })
}

// Answers leaderboard requests from `pages` and everything else from `other`.
function stubFetch({ pages = [leaderboardPage(1, 1, [ana])], other } = {}) {
  const fetchMock = vi.fn(async (path) => {
    if (path.startsWith('/api/leaderboard')) {
      const page = Number(new URL(path, 'http://test').searchParams.get('page'))
      return jsonResponse(pages[page - 1])
    }
    return other(path)
  })
  vi.stubGlobal('fetch', fetchMock)
  return fetchMock
}

function GameHarness({ game = wonGame }) {
  const [current, setCurrent] = useState(game)
  return <HanoiBoard game={current} onGameChange={setCurrent} />
}

beforeEach(() => {
  const meta = document.createElement('meta')
  meta.name = 'csrf-token'
  meta.content = 'test-csrf-token'
  document.head.append(meta)
})

test('shows the result only after the winning move has animated', async () => {
  window.matchMedia.mockImplementationOnce(() => ({ matches: false }))
  const user = userEvent.setup()
  stubFetch({ other: () => jsonResponse(wonGame) })
  render(<GameHarness game={{ ...wonGame, rods: { A: [1], B: [], C: [3, 2] }, move_count: '6', complete: false }} />)

  await user.click(screen.getByRole('button', { name: /Start, Rod A/ }))
  await user.click(screen.getByRole('button', { name: /Goal, Rod C/ }))

  await waitFor(() => expect(document.querySelector('.hanoi-disk-moving')).toBeInTheDocument())
  expect(screen.queryByRole('region', { name: 'Game complete!' })).not.toBeInTheDocument()
  expect(await screen.findByRole('region', { name: 'Game complete!' })).toBeVisible()
})

test('shows exact points and the leaderboard, and focuses the result', async () => {
  stubFetch()
  render(<GameHarness />)

  const results = screen.getByRole('region', { name: 'Game complete!' })
  expect(within(results).getByRole('heading', { name: 'Game complete!' })).toHaveFocus()
  expect(within(results).getByText('Points earned: 110')).toBeVisible()
  expect(within(results).getByText('Total points: 18446744073709551615')).toBeVisible()
  expect(await within(results).findByRole('rowheader', { name: '<b>Ana</b>' })).toBeVisible()
  expect(screen.getByRole('button', { name: 'Restart Game' })).toBeDisabled()
  expect(screen.getByRole('button', { name: /Goal, Rod C/ })).toBeDisabled()
})

test('explains a game that was finished before scoring', () => {
  stubFetch()
  render(<GameHarness game={{ ...wonGame, points_earned: null }} />)

  expect(screen.getByText(/finished before scoring began/)).toBeVisible()
})

test('Continue starts the next level for this round and returns focus to the game', async () => {
  const user = userEvent.setup()
  const fetchMock = stubFetch({ other: () => jsonResponse(nextGame) })
  render(<GameHarness />)

  await user.click(screen.getByRole('button', { name: 'Continue' }))

  await waitFor(() => expect(screen.queryByRole('region', { name: 'Game complete!' })).not.toBeInTheDocument())
  expect(fetchMock).toHaveBeenCalledWith('/api/continue/1', {
    method: 'POST',
    headers: { 'X-CSRF-Token': 'test-csrf-token' },
  })
  expect(screen.getByRole('status')).toHaveTextContent('Next game started.')
  expect(document.activeElement).toHaveClass('hanoi-game')
})

test('a failed Continue refreshes the saved game so it can be retried', async () => {
  const user = userEvent.setup()
  stubFetch({ other: (path) => (path === '/api/now' ? jsonResponse(wonGame) : jsonResponse({}, 500)) })
  render(<GameHarness />)

  await user.click(screen.getByRole('button', { name: 'Continue' }))

  await waitFor(() => expect(screen.getByRole('status')).toHaveTextContent('Continue request failed.'))
  expect(screen.getByRole('button', { name: 'Continue' })).toBeEnabled()
})

test('shows results in Spanish', async () => {
  stubFetch()
  render(<GameHarness />, { messages: spanish })

  expect(screen.getByRole('region', { name: '¡Juego completado!' })).toBeVisible()
  expect(screen.getByText('Puntos ganados: 110')).toBeVisible()
  expect(await screen.findByRole('columnheader', { name: 'Jugador' })).toBeVisible()
})

test('pages through the leaderboard', async () => {
  const user = userEvent.setup()
  stubFetch({
    pages: [
      leaderboardPage(1, 2, [ana]),
      leaderboardPage(2, 2, [{ rank: 11, nickname: 'Ben', total_score: '10' }]),
    ],
  })
  render(<Leaderboard />)

  expect(await screen.findByText('Page 1 of 2')).toBeVisible()
  expect(screen.getByRole('button', { name: 'Previous' })).toBeDisabled()
  await user.click(screen.getByRole('button', { name: 'Next' }))

  expect(await screen.findByRole('rowheader', { name: 'Ben' })).toBeVisible()
  expect(screen.getByRole('button', { name: 'Next' })).toBeDisabled()
})

test('offers a retry when the leaderboard cannot load', async () => {
  const user = userEvent.setup()
  const fetchMock = vi.fn()
    .mockResolvedValueOnce(jsonResponse({}, 500))
    .mockResolvedValue(jsonResponse(leaderboardPage(1, 1, [])))
  vi.stubGlobal('fetch', fetchMock)
  render(<Leaderboard />)

  expect(await screen.findByRole('alert')).toHaveTextContent('Could not load the leaderboard.')
  await user.click(screen.getByRole('button', { name: 'Try again' }))

  expect(await screen.findByText('No players on the leaderboard yet.')).toBeVisible()
})
