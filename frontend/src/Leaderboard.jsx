import { useEffect, useState } from 'react'
import { useTranslation } from './translations'

// Fetches one page of the ranking; `attempt` lets the player retry after a failure.
function useLeaderboardPage(page, attempt) {
  const [result, setResult] = useState({ data: null, failed: false })

  useEffect(() => {
    const controller = new AbortController()

    async function load() {
      try {
        const response = await fetch(`/games/api/leaderboard?page=${page}`, { signal: controller.signal })
        if (!response.ok) throw new Error(`Request failed: ${response.status}`)
        setResult({ data: await response.json(), failed: false })
      } catch (error) {
        if (error.name !== 'AbortError') setResult({ data: null, failed: true })
      }
    }

    load()
    return () => controller.abort()
  }, [page, attempt])

  return result
}

export default function Leaderboard() {
  const t = useTranslation()
  const [page, setPage] = useState(1)
  const [attempt, setAttempt] = useState(0)
  const { data, failed } = useLeaderboardPage(page, attempt)

  if (failed) {
    return (
      <div className="leaderboard">
        <p className="error" role="alert">{t('leaderboard_failed')}</p>
        <button type="button" onClick={() => setAttempt(attempt + 1)}>{t('retry')}</button>
      </div>
    )
  }
  if (!data) return <p className="leaderboard">{t('leaderboard_loading')}</p>

  return (
    <div className="leaderboard">
      {data.entries.length === 0 ? <p>{t('leaderboard_empty')}</p> : (
        <table>
          <caption className="visually-hidden">{t('leaderboard')}</caption>
          <thead>
            <tr>
              <th scope="col">{t('rank')}</th>
              <th scope="col">{t('player')}</th>
              <th scope="col">{t('points')}</th>
            </tr>
          </thead>
          <tbody>
            {data.entries.map(({ rank, nickname, total_score: totalScore }) => (
              <tr key={rank}>
                <td>{rank}</td>
                <th scope="row">{nickname}</th>
                <td>{totalScore}</td>
              </tr>
            ))}
          </tbody>
        </table>
      )}
      {data.total_pages > 1 && (
        <nav className="leaderboard-pages" aria-label={t('leaderboard_pages')}>
          <button type="button" onClick={() => setPage(page - 1)} disabled={page <= 1}>{t('previous_page')}</button>
          <span>{t('page_of', { page: data.page, total: data.total_pages })}</span>
          <button type="button" onClick={() => setPage(page + 1)} disabled={page >= data.total_pages}>{t('next_page')}</button>
        </nav>
      )}
    </div>
  )
}
