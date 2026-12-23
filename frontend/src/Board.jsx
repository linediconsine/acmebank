const COLUMNS = [
  { rod: 'A', name: 'Start' },
  { rod: 'B', name: 'Spare' },
  { rod: 'C', name: 'Goal' },
]
const BASE_Y = 240
const STACK_HEIGHT = 190

function Column({ rod, name, index, disks, diskCount, selected, locked, animation, onClickHandler }) {
  const diskHeight = STACK_HEIGHT / Math.max(diskCount, 3)
  const isAnimating = animation?.source === rod

  return (
    <button
      type="button"
      className={`hanoi-column${isAnimating ? ' hanoi-column-animating' : ''}`}
      data-rod={rod}
      aria-pressed={selected}
      disabled={locked}
      onClick={() => onClickHandler(rod)}
    >
      <svg className="hanoi-tower" viewBox="0 0 200 250" aria-hidden="true">
        <rect x="96" y="35" width="8" height="205" rx="4" fill="#75849e" />
        <rect x="15" y={BASE_Y} width="170" height="8" rx="4" fill="#34445f" />
        {disks.map((disk, position) => {
          const width = 30 + (disk / diskCount) * 130
          const moving = isAnimating && animation.disk === disk
          return (
            <rect
              key={disk}
              data-disk={disk}
              className={moving ? 'hanoi-disk-moving' : undefined}
              style={moving ? {
                '--move-x': `${(COLUMNS.findIndex((column) => column.rod === animation.destination) - index) * 200}px`,
                '--move-y': `${(position - animation.destinationPosition) * diskHeight}px`,
              } : undefined}
              x={100 - width / 2}
              y={BASE_Y - (position + 1) * diskHeight}
              width={width}
              height={diskHeight}
              rx={Math.min(4, diskHeight / 3)}
              fill="#2675ad"
              stroke="white"
              strokeWidth={Math.min(1, diskHeight / 4)}
            />
          )
        })}
      </svg>
      <span>{name}</span>
      <span className="visually-hidden">, Rod {rod}, bottom to top: {disks.join(', ') || 'empty'}</span>
    </button>
  )
}

export default function Board({ game, selected, locked, animation, onClickHandler }) {
  return (
    <div className="hanoi-board">
      {COLUMNS.map(({ rod, name }, index) => (
        <Column
          key={rod}
          rod={rod}
          name={name}
          index={index}
          disks={game.rods[rod]}
          diskCount={game.disk_count}
          selected={selected === rod}
          locked={locked}
          animation={animation}
          onClickHandler={onClickHandler}
        />
      ))}
    </div>
  )
}
