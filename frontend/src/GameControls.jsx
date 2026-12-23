import { useTranslation } from './translations'

export default function GameControls({ game, locked, onSolve, onRestart }) {
  const t = useTranslation()
  return (
    <section className="game-controls" aria-label={t('controls')}>
      <p className="game-summary">
        <span className="game-stat">
          <span className="game-stat-label">{t('moves')}<span className="visually-hidden">: </span></span>
          <strong>{game.move_count}</strong>
        </span>
        <span className="visually-hidden"> · </span>
        <span className={`game-stat game-stat-status${game.complete ? ' game-stat-complete' : ''}`}>
          <span className="game-stat-label">{t('status')}<span className="visually-hidden">: </span></span>
          <strong>{t(game.complete ? 'complete' : 'in_progress')}</strong>
        </span>
      </p>
      <div className="game-control-actions">
        <button type="button" onClick={onSolve} disabled={locked || game.complete}>
          {t('solve')}
        </button>
        <button type="button" className="restart-game" onClick={onRestart} disabled={locked || game.complete}>
          {t('restart')}
        </button>
      </div>
    </section>
  )
}
