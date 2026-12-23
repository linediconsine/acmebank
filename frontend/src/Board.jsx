import { useTranslation } from './translations'

const COLUMNS = [
  { rod: 'A', name: 'start' },
  { rod: 'B', name: 'spare' },
  { rod: 'C', name: 'goal' },
]
const BASE_Y = 240
const STACK_HEIGHT = 160
const MAX_DISK_HEIGHT = 30

// Brand colors: gold marks the smallest disk, as in the logo; the rest alternate.
function diskColor(disk) {
  if (disk === 1) return '#f2b134'
  return disk % 2 === 0 ? '#0e7c66' : '#12263a'
}

function Column({ rod, name, index, disks, diskCount, selected, locked, animation, onClickHandler }) {
  const t = useTranslation()
  const diskHeight = Math.min(MAX_DISK_HEIGHT, STACK_HEIGHT / diskCount)
  const isAnimating = animation?.source === rod

  return (
    <button
      type="button"
      className={`hanoi-column${isAnimating ? ' hanoi-column-animating' : ''}`}
      data-rod={rod}
      aria-label={t('rod_label', { name: t(name), rod, disks: disks.join(', ') || t('empty') })}
      aria-pressed={selected}
      disabled={locked}
      onClick={() => onClickHandler(rod)}
    >
      <svg className="hanoi-tower" viewBox="0 50 200 200" aria-hidden="true">
        <rect x="96" y="70" width="8" height="174" rx="4" fill="#c3d1cd" />
        <rect x="8" y={BASE_Y} width="184" height="8" rx="4" fill="#8fa39e" />
        {disks.map((disk, position) => {
          const width = 40 + (disk / diskCount) * 140
          const moving = isAnimating && animation.disk === disk
          const lifted = selected && position === disks.length - 1
          return (
            <rect
              key={disk}
              data-disk={disk}
              className={`hanoi-disk${moving ? ' hanoi-disk-moving' : ''}${lifted ? ' hanoi-disk-lifted' : ''}`}
              style={moving ? {
                '--move-x': `${(COLUMNS.findIndex((column) => column.rod === animation.destination) - index) * 200}px`,
                '--move-y': `${(position - animation.destinationPosition) * diskHeight}px`,
              } : undefined}
              x={100 - width / 2}
              y={BASE_Y - (position + 1) * diskHeight}
              width={width}
              height={diskHeight}
              rx={Math.min(12, diskHeight / 2)}
              fill={diskColor(disk)}
              stroke="white"
              strokeWidth={Math.min(2, diskHeight / 5)}
            />
          )
        })}
      </svg>
      <span className="hanoi-label">{t(name)}</span>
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
