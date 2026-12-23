import { useEffect, useRef, useState } from 'react'
import Board from './Board'
import GameControls from './GameControls'

const ANIMATION_MS = 450

function Notification({ message }) {
  return <p className="hanoi-toast" role="status" aria-atomic="true">{message}</p>
}

export default function HanoiBoard({ game, onGameChange }) {
  const [selected, setSelected] = useState(null)
  const [message, setMessage] = useState('')
  const [locked, setLocked] = useState(false)
  const [animation, setAnimation] = useState(null)
  const busy = useRef(false)
  const timer = useRef(null)

  useEffect(() => () => clearTimeout(timer.current), [])

  async function refreshAfterFailure(reason, action = 'move') {
    try {
      const response = await fetch('/api/now')
      if (response.status === 401) {
        setMessage('Session expired. Reload the page to sign in.')
        return false
      }
      if (!response.ok) throw new Error(`Request failed: ${response.status}`)
      onGameChange(await response.json())
      setMessage(`${reason} The ${action} outcome was uncertain; the board has been refreshed.`)
      return true
    } catch {
      setMessage(`${reason} Could not refresh the game. Reload the page before playing again.`)
      return false
    }
  }

  async function move(source, destination) {
    busy.current = true
    setLocked(true)
    setSelected(null)
    setMessage('')
    const token = document.querySelector('meta[name="csrf-token"]')?.content
    if (!token) {
      setMessage('Could not submit the move: missing security token. Reload the page.')
      busy.current = false
      setLocked(false)
      return
    }

    let response
    let updated
    try {
      const disk = game.rods[source].at(-1)
      response = await fetch(`/api/move/${disk}-to-${destination}`, {
        method: 'POST',
        headers: { 'X-CSRF-Token': token },
      })
      if (response.status === 401) {
        setMessage('Session expired. Reload the page to sign in.')
        return
      }
      if (response.status === 422) {
        setMessage('Move not valid')
        busy.current = false
        setLocked(false)
        return
      }
      if (!response.ok) throw new Error(`Request failed: ${response.status}`)
      updated = await response.json()

      if (window.matchMedia('(prefers-reduced-motion: reduce)').matches) {
        onGameChange(updated)
        busy.current = false
        setLocked(false)
        return
      }

      setAnimation({ source, destination, disk, destinationPosition: game.rods[destination].length })
      timer.current = setTimeout(() => {
        onGameChange(updated)
        setAnimation(null)
        busy.current = false
        setLocked(false)
      }, ANIMATION_MS)
    } catch (error) {
      const reason = error instanceof TypeError ? 'Network error.' : 'Move request failed.'
      const refreshed = await refreshAfterFailure(reason)
      if (refreshed) {
        busy.current = false
        setLocked(false)
      }
    }
  }

  async function solve() {
    if (busy.current) return
    busy.current = true
    setLocked(true)
    setSelected(null)
    setMessage('')

    try {
      const response = await fetch('/api/solve')
      if (response.status === 401) {
        setMessage('Session expired. Reload the page to sign in.')
        return
      }
      if (!response.ok) throw new Error(`Request failed: ${response.status}`)
      const result = await response.json()
      if (result?.complete === true) {
        setMessage('The game is already complete. Reload the page to refresh the board.')
        return
      }
      const next = result?.next_move
      if (
        result?.complete !== false ||
        !next ||
        !Object.hasOwn(game.rods, next.from) ||
        !Object.hasOwn(game.rods, next.to) ||
        next.from === next.to ||
        game.rods[next.from].at(-1) !== next.disk
      ) {
        setMessage('The suggested move does not match the board. Reload the page.')
        return
      }
      await move(next.from, next.to)
    } catch (error) {
      setMessage(error instanceof TypeError ? 'Network error while requesting a solution.' : 'Could not request a solution.')
      busy.current = false
      setLocked(false)
    }
  }

  async function restart() {
    if (busy.current || !window.confirm('Restart this game? Your current progress will be lost.')) return
    busy.current = true
    setLocked(true)
    setSelected(null)
    setMessage('')

    const token = document.querySelector('meta[name="csrf-token"]')?.content
    if (!token) {
      setMessage('Could not restart the game: missing security token. Reload the page.')
      busy.current = false
      setLocked(false)
      return
    }

    try {
      const response = await fetch('/api/newGame', {
        method: 'POST',
        headers: { 'X-CSRF-Token': token },
      })
      if (response.status === 401) {
        setMessage('Session expired. Reload the page to sign in.')
        return
      }
      if (!response.ok) throw new Error(`Request failed: ${response.status}`)
      onGameChange(await response.json())
      setMessage('Game restarted.')
      busy.current = false
      setLocked(false)
    } catch (error) {
      const reason = error instanceof TypeError ? 'Network error.' : 'Restart request failed.'
      const refreshed = await refreshAfterFailure(reason, 'restart')
      if (refreshed) {
        busy.current = false
        setLocked(false)
      }
    }
  }

  function activateColumn(rod) {
    if (busy.current) return
    if (!selected) {
      if (!game.rods[rod].length) {
        setMessage('Choose a rod with a disk.')
        return
      }
      setMessage('')
      setSelected(rod)
    } else if (selected === rod) {
      setSelected(null)
      setMessage('')
    } else {
      move(selected, rod)
    }
  }

  return (
    <div className="hanoi-game">
      <GameControls game={game} locked={locked} onSolve={solve} onRestart={restart} />
      <div className="hanoi-play-area">
        <Board game={game} selected={selected} locked={locked} animation={animation} onClickHandler={activateColumn} />
        <div className="hanoi-feedback">
          <Notification message={message} />
          <p className="hanoi-hint">Tap a rod to pick up its top disk, then tap where it goes. Solve plays the next best move.</p>
        </div>
      </div>
    </div>
  )
}
