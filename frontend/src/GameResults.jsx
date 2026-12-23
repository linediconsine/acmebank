import { useEffect, useRef } from 'react'
import Leaderboard from './Leaderboard'
import { useTranslation } from './translations'

// Shown once a board is complete, until the player chooses to continue.
export default function GameResults({ game, locked, onContinue }) {
  const t = useTranslation()
  const heading = useRef(null)

  // Announce the win and give keyboard users a starting point.
  useEffect(() => {
    heading.current.focus()
  }, [])

  return (
    <section className="game-results" aria-labelledby="game-results-title">
      <h2 id="game-results-title" ref={heading} tabIndex={-1}>{t('results_title')}</h2>
      <p>
        {game.points_earned == null ? t('results_no_points') : t('results_points', { points: game.points_earned })}
      </p>
      <p className="game-results-total">{t('results_total', { total: game.total_score })}</p>
      <button type="button" onClick={onContinue} disabled={locked}>{t('continue')}</button>
      <h3>{t('leaderboard')}</h3>
      <Leaderboard />
    </section>
  )
}
