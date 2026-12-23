import react from '@vitejs/plugin-react'
import { defineConfig } from 'vite'
import { fileURLToPath } from 'node:url'

const backend = process.env.VITE_BACKEND_URL || 'http://127.0.0.1:3000'

export default defineConfig(({ command }) => ({
  // Rails serves the app under /games. In development Vite's own files live
  // under /games/vite/, and everything else under /games is proxied to Rails.
  base: command === 'build' ? '/games/frontend/' : '/games/vite/',
  plugins: [react()],
  server: {
    host: 'localhost',
    port: 5173,
    strictPort: true,
    proxy: {
      '^/games(?!/vite/)': { target: backend },
    },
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
