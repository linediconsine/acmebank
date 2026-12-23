import 'vite/modulepreload-polyfill'
import '@vitejs/plugin-react/preamble'
import { StrictMode } from 'react'
import { createRoot } from 'react-dom/client'
import App from './App.jsx'
import TranslationsProvider from './TranslationsProvider.jsx'

const root = document.getElementById('game-root')
const messages = JSON.parse(root.dataset.translations)

createRoot(root).render(
  <StrictMode>
    <TranslationsProvider messages={messages}>
      <App />
    </TranslationsProvider>
  </StrictMode>,
)
