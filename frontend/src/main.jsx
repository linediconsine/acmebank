import 'vite/modulepreload-polyfill'
import '@vitejs/plugin-react/preamble'
import { StrictMode } from 'react'
import { createRoot } from 'react-dom/client'
import App from './App.jsx'

createRoot(document.getElementById('game-root')).render(
  <StrictMode>
    <App />
  </StrictMode>,
)
