import { useEffect, useState } from 'react'
import HanoiBoard from './HanoiBoard'
import './App.css'

function Stat({ label, value }) {
  return (
    <span className="game-stat">
      <span className="game-stat-label">{label}<span className="visually-hidden">: </span></span>
      <strong>{value}</strong>
    </span>
  )
}

function App() {
  const [game, setGame] = useState(null)
  const [message, setMessage] = useState('Loading your game…')

  useEffect(() => {
    const controller = new AbortController()

    async function loadGame() {
      try {
        // Same-origin requests send the HttpOnly login cookie automatically.
        const response = await fetch('/api/now', { signal: controller.signal })
        if (response.status === 401) return setMessage('Session expired. Reload the page to sign in.')
        if (!response.ok) throw new Error(`Request failed: ${response.status}`)
        setGame(await response.json())
      } catch (error) {
        if (error.name !== 'AbortError') setMessage(`Could not load the game. ${error.message}`)
      }
    }

    loadGame()
    return () => controller.abort()
  }, [])

  if (!game) return <p className="game-status" role="status">{message}</p>

  return (
    <section className="game-session" aria-label="Tower of Hanoi game">
      <p className="game-summary">
        <Stat label="Moves" value={game.move_count} />
        <span className="visually-hidden"> · </span>
        <span className={`game-stat game-stat-status${game.complete ? ' game-stat-complete' : ''}`}>
          <strong>{game.complete ? 'Complete' : 'In progress'}</strong>
        </span>
      </p>
      <HanoiBoard game={game} onGameChange={setGame} />
    </section>
  )
}

export default App
