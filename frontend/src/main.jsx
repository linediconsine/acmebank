import 'vite/modulepreload-polyfill'
import '@vitejs/plugin-react/preamble'
import { StrictMode } from 'react'
import { createRoot } from 'react-dom/client'
import App from './App.jsx'
import Leaderboard from './Leaderboard.jsx'
import TranslationsProvider from './TranslationsProvider.jsx'

// Mounts a view if the Rails page provides its root element.
function mount(rootId, view) {
  const root = document.getElementById(rootId)
  if (!root) return

  createRoot(root).render(
    <StrictMode>
      <TranslationsProvider messages={JSON.parse(root.dataset.translations)}>
        {view}
      </TranslationsProvider>
    </StrictMode>,
  )
}

mount('game-root', <App />)
mount('leaderboard-root', <Leaderboard />)
