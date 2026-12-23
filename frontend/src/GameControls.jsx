export default function GameControls({ game, locked, onSolve, onRestart }) {
  return (
    <section className="game-controls" aria-label="Game controls">
      <p className="game-summary">
        <span className="game-stat">
          <span className="game-stat-label">Moves<span className="visually-hidden">: </span></span>
          <strong>{game.move_count}</strong>
        </span>
        <span className="visually-hidden"> · </span>
        <span className={`game-stat game-stat-status${game.complete ? ' game-stat-complete' : ''}`}>
          <strong>{game.complete ? 'Complete' : 'In progress'}</strong>
        </span>
      </p>
      <div className="game-control-actions">
        <button type="button" onClick={onSolve} disabled={locked || game.complete}>
          Solve
        </button>
        <button type="button" className="restart-game" onClick={onRestart} disabled={locked}>
          Restart Game
        </button>
      </div>
    </section>
  )
}
