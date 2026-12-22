import { useEffect, useState } from 'react'
import './App.css'

function App() {
  const [game, setGame] = useState(null)
  const [message, setMessage] = useState('Loading your game…')

  useEffect(() => {
    const controller = new AbortController()

    async function loadGame() {
      try {
        // Same-origin requests send the HttpOnly login cookie automatically.
        const response = await fetch('/api/now', { signal: controller.signal })
        if (response.status === 404) return setMessage('No game yet.')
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

  if (!game) return <p className="game-status">{message}</p>

  return (
    <section>
      <p>
        Disks: {game.disk_count} · Moves: {game.move_count} · {game.complete ? 'Complete' : 'In progress'}
      </p>
      <ul className="game-status">
        {Object.entries(game.rods).map(([rod, disks]) => (
          <li key={rod}>
            Rod {rod} (bottom to top): {disks.join(', ') || 'empty'}
          </li>
        ))}
      </ul>
    </section>
  )
}

export default App
