import { useEffect, useRef, useState } from 'react'
import Board from './Board'
import GameControls from './GameControls'
import GameResults from './GameResults'
import { useTranslation } from './translations'
import { withViewTransition } from './viewTransition'

const ANIMATION_MS = 450

function csrfToken() {
  return document.querySelector('meta[name="csrf-token"]')?.content
}

function Notification({ message }) {
  return <p className="hanoi-toast" role="status" aria-atomic="true">{message}</p>
}

export default function HanoiBoard({ game, onGameChange }) {
  const t = useTranslation()
  const [selected, setSelected] = useState(null)
  const [message, setMessage] = useState('')
  const [locked, setLocked] = useState(false)
  const [animation, setAnimation] = useState(null)
  const busy = useRef(false)
  const timer = useRef(null)
  const container = useRef(null)
  const shownRound = useRef(game.round)

  useEffect(() => () => clearTimeout(timer.current), [])

  // A new board replaces the button that was used, so move focus back to the game.
  useEffect(() => {
    if (shownRound.current === game.round) return
    shownRound.current = game.round
    container.current.focus()
  }, [game.round])

  async function refreshAfterFailure(network, action = 'move') {
    const messageKey = `${action}_${network ? 'network' : 'failed'}`
    try {
      const response = await fetch('/games/api/now')
      if (response.status === 401) {
        setMessage(t('session_expired'))
        return false
      }
      if (!response.ok) throw new Error(`Request failed: ${response.status}`)
      onGameChange(await response.json())
      setMessage(t(`${messageKey}_refreshed`))
      return true
    } catch {
      setMessage(t(`${messageKey}_refresh_failed`))
      return false
    }
  }

  async function move(source, destination) {
    busy.current = true
    setLocked(true)
    setSelected(null)
    setMessage('')
    const token = csrfToken()
    if (!token) {
      setMessage(t('missing_move_token'))
      busy.current = false
      setLocked(false)
      return
    }

    let response
    let updated
    try {
      const disk = game.rods[source].at(-1)
      response = await fetch(`/games/api/move/${disk}-to-${destination}`, {
        method: 'POST',
        headers: { 'X-CSRF-Token': token },
      })
      if (response.status === 401) {
        setMessage(t('session_expired'))
        return
      }
      if (response.status === 422) {
        setMessage(t('invalid_move'))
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
      const refreshed = await refreshAfterFailure(error instanceof TypeError)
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
      const response = await fetch('/games/api/solve')
      if (response.status === 401) {
        setMessage(t('session_expired'))
        return
      }
      if (!response.ok) throw new Error(`Request failed: ${response.status}`)
      const result = await response.json()
      if (result?.complete === true) {
        setMessage(t('already_complete'))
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
        setMessage(t('stale_suggestion'))
        return
      }
      await move(next.from, next.to)
    } catch (error) {
      setMessage(t(error instanceof TypeError ? 'solve_network_error' : 'solve_failed'))
      busy.current = false
      setLocked(false)
    }
  }

  // Restart and continue both replace the whole board with a new one from the
  // server. `action` picks the matching error messages; `show` displays the board.
  async function replaceBoard(path, action, successMessage, show = onGameChange) {
    busy.current = true
    setLocked(true)
    setSelected(null)
    setMessage('')

    const token = csrfToken()
    if (!token) {
      setMessage(t(`missing_${action}_token`))
      busy.current = false
      setLocked(false)
      return
    }

    try {
      const response = await fetch(path, {
        method: 'POST',
        headers: { 'X-CSRF-Token': token },
      })
      if (response.status === 401) {
        setMessage(t('session_expired'))
        return
      }
      if (!response.ok) throw new Error(`Request failed: ${response.status}`)
      const newGame = await response.json()
      await show(newGame)
      setMessage(t(successMessage))
      busy.current = false
      setLocked(false)
    } catch (error) {
      const refreshed = await refreshAfterFailure(error instanceof TypeError, action)
      if (refreshed) {
        busy.current = false
        setLocked(false)
      }
    }
  }

  function restart() {
    if (busy.current || !window.confirm(t('restart_confirm'))) return
    replaceBoard('/games/api/newGame', 'restart', 'restarted')
  }

  // Sending the round makes a repeated request harmless.
  function continueGame() {
    if (busy.current) return
    replaceBoard(`/games/api/continue/${game.round}`, 'continue', 'continued',
      (newGame) => withViewTransition(() => onGameChange(newGame)))
  }

  function activateColumn(rod) {
    if (busy.current) return
    if (!selected) {
      if (!game.rods[rod].length) {
        setMessage(t('select_disk'))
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
    <div className="hanoi-game" ref={container} tabIndex={-1}>
      {game.complete && <GameResults game={game} locked={locked} message={message} onContinue={continueGame} />}
      <GameControls game={game} locked={locked} onSolve={solve} onRestart={restart} />
      <div className="hanoi-play-area">
        <Board game={game} selected={selected} locked={locked || game.complete} animation={animation} onClickHandler={activateColumn} />
        <div className="hanoi-feedback">
          <Notification message={message} />
          <p className="hanoi-hint">{t('hint')}</p>
        </div>
      </div>
    </div>
  )
}
