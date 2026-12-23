import { screen } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import { expect, test, vi } from 'vitest'
import GameControls from './GameControls'
import { render } from './test/render'

function game(overrides = {}) {
  return {
    disk_count: 3,
    rods: { A: [3, 2, 1], B: [], C: [] },
    move_count: '7',
    complete: false,
    ...overrides,
  }
}

test('shows the game state and exposes the two actions', async () => {
  const user = userEvent.setup()
  const onSolve = vi.fn()
  const onRestart = vi.fn()
  render(<GameControls game={game()} locked={false} onSolve={onSolve} onRestart={onRestart} />)

  expect(screen.getByText('7')).toBeVisible()
  expect(screen.getByText('In progress')).toBeVisible()
  await user.click(screen.getByRole('button', { name: 'Solve' }))
  await user.click(screen.getByRole('button', { name: 'Restart Game' }))
  expect(onSolve).toHaveBeenCalledOnce()
  expect(onRestart).toHaveBeenCalledOnce()
})

test('disables solving a completed game while keeping restart available', () => {
  render(
    <GameControls
      game={game({ complete: true })}
      locked={false}
      onSolve={vi.fn()}
      onRestart={vi.fn()}
    />,
  )

  expect(screen.getByText('Complete')).toBeVisible()
  expect(screen.getByRole('button', { name: 'Solve' })).toBeDisabled()
  expect(screen.getByRole('button', { name: 'Restart Game' })).toBeEnabled()
})

test('disables both actions while the game is busy', () => {
  render(<GameControls game={game()} locked onSolve={vi.fn()} onRestart={vi.fn()} />)

  expect(screen.getByRole('button', { name: 'Solve' })).toBeDisabled()
  expect(screen.getByRole('button', { name: 'Restart Game' })).toBeDisabled()
})
