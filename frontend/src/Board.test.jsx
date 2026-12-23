import { screen } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import { expect, test, vi } from 'vitest'
import Board from './Board'
import { render } from './test/render'

const game = {
  disk_count: 3,
  rods: { A: [3, 2, 1], B: [2], C: [] },
  move_count: '1',
  complete: false,
}

test('announces each rod and its disks in bottom-to-top order', () => {
  render(<Board game={game} selected={null} locked={false} onClickHandler={vi.fn()} />)

  expect(screen.getByRole('button', {
    name: 'Start, Rod A, bottom to top: 3, 2, 1',
  })).toBeVisible()
  expect(screen.getByRole('button', {
    name: 'Spare, Rod B, bottom to top: 2',
  })).toBeVisible()
  expect(screen.getByRole('button', {
    name: 'Goal, Rod C, bottom to top: empty',
  })).toBeVisible()
})

test('exposes selection and sends the selected rod to the user interaction handler', async () => {
  const user = userEvent.setup()
  const onClickHandler = vi.fn()
  const { rerender } = render(
    <Board game={game} selected={null} locked={false} onClickHandler={onClickHandler} />,
  )

  await user.click(screen.getByRole('button', { name: /Start, Rod A/ }))
  expect(onClickHandler).toHaveBeenCalledWith('A')

  rerender(<Board game={game} selected="A" locked={false} onClickHandler={onClickHandler} />)
  expect(screen.getByRole('button', { name: /Start, Rod A/ })).toHaveAttribute('aria-pressed', 'true')
})

test('prevents all rod interactions while locked', () => {
  render(<Board game={game} selected={null} locked onClickHandler={vi.fn()} />)

  for (const button of screen.getAllByRole('button')) {
    expect(button).toBeDisabled()
  }
})
