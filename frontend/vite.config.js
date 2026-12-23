import react from '@vitejs/plugin-react'
import { defineConfig } from 'vite'
import { fileURLToPath } from 'node:url'

const backend = process.env.VITE_BACKEND_URL || 'http://127.0.0.1:3000'

export default defineConfig(({ command }) => ({
  base: command === 'build' ? '/frontend/' : '/',
  plugins: [react()],
  server: {
    host: 'localhost',
    port: 5173,
    strictPort: true,
    proxy: Object.fromEntries(
      ['/api', '/login', '/logout', '/register', '/games', '/leaderboard', '/settings', '/welcome', '/health', '/assets', '/icon.png', '/icon.svg', '/acme-bank-logo.png']
        .map((path) => [path, { target: backend }]),
    ),
  },
  build: {
    outDir: fileURLToPath(new URL('../backend/public/frontend', import.meta.url)),
    emptyOutDir: false,
    cssCodeSplit: false,
    rolldownOptions: {
      input: fileURLToPath(new URL('./src/main.jsx', import.meta.url)),
      output: {
        entryFileNames: 'game.js',
        assetFileNames: (asset) => asset.names.some((name) => name.endsWith('.css'))
          ? 'game.css'
          : 'assets/[name]-[hash][extname]',
      },
    },
  },
}))
