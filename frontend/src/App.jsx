import { useEffect, useState } from 'react'
import HanoiBoard from './HanoiBoard'
import { useTranslation } from './translations'
import './App.css'

function App() {
  const t = useTranslation()
  const [game, setGame] = useState(null)
  const [message, setMessage] = useState(t('loading'))

  useEffect(() => {
    const controller = new AbortController()

    async function loadGame() {
      try {
        // Same-origin requests send the HttpOnly login cookie automatically.
        const response = await fetch('/games/api/now', { signal: controller.signal })
        if (response.status === 401) return setMessage(t('session_expired'))
        if (!response.ok) return setMessage(t('load_request_failed', { status: response.status }))
        setGame(await response.json())
      } catch (error) {
        if (error.name !== 'AbortError') setMessage(t(error instanceof TypeError ? 'load_network_failed' : 'load_failed'))
      }
    }

    loadGame()
    return () => controller.abort()
  }, [t])

  if (!game) return <p className="game-status" role="status">{message}</p>

  return (
    <section className="game-session" aria-label={t('region')}>
      <HanoiBoard game={game} onGameChange={setGame} />
    </section>
  )
}

export default App
