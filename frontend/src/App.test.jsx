import { render, screen } from '@testing-library/react'
import { afterEach, expect, test, vi } from 'vitest'
import App from './App'

const initialGame = {
  disk_count: 3,
  rods: { A: [3, 2, 1], B: [], C: [] },
  move_count: '0',
  complete: false,
}

afterEach(() => vi.unstubAllGlobals())

test('loads and presents the authenticated game', async () => {
  vi.stubGlobal('fetch', vi.fn().mockResolvedValue(
    new Response(JSON.stringify(initialGame), { status: 200 }),
  ))

  render(<App />)

  expect(screen.getByRole('status')).toHaveTextContent('Loading your game')
  expect(await screen.findByRole('region', { name: 'Tower of Hanoi game' })).toBeVisible()
  expect(screen.getByRole('button', { name: /Start, Rod A, bottom to top: 3, 2, 1/ })).toBeVisible()
  expect(fetch).toHaveBeenCalledWith('/api/now', expect.objectContaining({
    signal: expect.any(AbortSignal),
  }))
})

test.each([
  [401, 'Session expired. Reload the page to sign in.'],
  [503, 'Could not load the game. Request failed: 503'],
])('presents a useful message when loading returns %s', async (status, message) => {
  vi.stubGlobal('fetch', vi.fn().mockResolvedValue(new Response(null, { status })))

  render(<App />)

  expect(await screen.findByRole('status')).toHaveTextContent(message)
  expect(screen.queryByRole('region', { name: 'Tower of Hanoi game' })).not.toBeInTheDocument()
})

test('presents an aborted network failure without showing a stale game', async () => {
  vi.stubGlobal('fetch', vi.fn().mockRejectedValue(new TypeError('Failed to fetch')))

  render(<App />)

  expect(await screen.findByRole('status')).toHaveTextContent(
    'Could not load the game. Failed to fetch',
  )
})
