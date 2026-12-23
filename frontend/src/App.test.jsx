import { screen, waitFor } from '@testing-library/react'
import { afterEach, expect, test, vi } from 'vitest'
import App from './App'
import { render, spanish } from './test/render'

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
  expect(fetch).toHaveBeenCalledWith('/games/api/now', expect.objectContaining({
    signal: expect.any(AbortSignal),
  }))
})

test.each([
  [401, 'Session expired. Reload the page to sign in.'],
  [503, 'Could not load the game. Request failed: 503'],
])('presents a useful message when loading returns %s', async (status, message) => {
  vi.stubGlobal('fetch', vi.fn().mockResolvedValue(new Response(null, { status })))

  render(<App />)

  await waitFor(() => expect(screen.getByRole('status')).toHaveTextContent(message))
  expect(screen.queryByRole('region', { name: 'Tower of Hanoi game' })).not.toBeInTheDocument()
})

test('presents an aborted network failure without showing a stale game', async () => {
  vi.stubGlobal('fetch', vi.fn().mockRejectedValue(new TypeError('Failed to fetch')))

  render(<App />)

  await waitFor(() => expect(screen.getByRole('status')).toHaveTextContent(
    'Could not load the game. Failed to fetch',
  ))
})

test('loads the game and reports request errors in Spanish', async () => {
  vi.stubGlobal('fetch', vi.fn().mockResolvedValue(new Response(null, { status: 503 })))
  render(<App />, { messages: spanish })
  expect(screen.getByRole('status')).toHaveTextContent('Cargando tu juego')
  await waitFor(() => expect(screen.getByRole('status')).toHaveTextContent('No se pudo cargar el juego. La solicitud falló: 503'))
})

test('presents the loaded game with Spanish accessible names', async () => {
  vi.stubGlobal('fetch', vi.fn().mockResolvedValue(
    new Response(JSON.stringify(initialGame), { status: 200 }),
  ))
  render(<App />, { messages: spanish })

  expect(await screen.findByRole('region', { name: 'Juego de las Torres de Hanói' })).toBeVisible()
  expect(screen.getByRole('button', { name: /Inicio, varilla A, de abajo hacia arriba: 3, 2, 1/ })).toBeVisible()
  expect(screen.getByRole('button', { name: 'Resolver' })).toBeVisible()
})
