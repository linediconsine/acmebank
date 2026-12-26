import { defineConfig } from '@playwright/test'
import { railsServer } from './playwright.config.js'

// Records the demo videos in demo/. These are not part of the test suite.
export default defineConfig({
  testDir: './demo',
  workers: 1,
  timeout: 15 * 60_000,
  use: { baseURL: 'http://127.0.0.1:3219' },
  webServer: railsServer({
    port: 3219,
    database: 'playwright-demo',
    setup: 'db:schema:load',
    env: { HANOI_DISKS: '10', HANOI_SCRAMBLE: 'false', RACK_ATTACK_API_LIMIT: '100000' },
  }),
})
