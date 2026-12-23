import { useEffect, useRef } from 'react'
import Leaderboard from './Leaderboard'
import { useTranslation } from './translations'
import './GameResults.css'

const CONFETTI_PIECES = 14

// Covers the whole page once a board is complete, until the player continues.
export default function GameResults({ game, locked, message, onContinue }) {
  const t = useTranslation()
  const dialog = useRef(null)

  // A modal dialog focuses Continue and keeps the page behind it inert.
  useEffect(() => {
    if (!dialog.current.open) dialog.current.showModal()
  }, [])

  return (
    <dialog
      ref={dialog}
      className="game-results"
      aria-labelledby="game-results-title"
      // Only Continue leaves the results, so Esc must not close them.
      closedby="none"
      onCancel={(event) => event.preventDefault()}
      onClose={() => dialog.current?.showModal()}
    >
      <div className="confetti" aria-hidden="true">
        {Array.from({ length: CONFETTI_PIECES }, (_, piece) => <span key={piece} style={{ '--piece': piece }} />)}
      </div>
      <div className="game-results-content">
        <h2 id="game-results-title">{t('results_title')}</h2>
        <p className="game-results-points">
          {game.points_earned == null ? t('results_no_points') : t('results_points', { points: game.points_earned })}
        </p>
        <p className="game-results-total">{t('results_total', { total: game.total_score })}</p>
        {message && <p className="game-results-message" role="alert">{message}</p>}
        <button type="button" className="game-results-continue" onClick={onContinue} disabled={locked}>
          {t('continue')}
        </button>
        <h3>{t('leaderboard')}</h3>
        <Leaderboard />
      </div>
    </dialog>
  )
}
