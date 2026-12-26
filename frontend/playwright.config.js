import { defineConfig } from '@playwright/test'

const baseURL = process.env.PLAYWRIGHT_BASE_URL

// A Rails test server with its own database and three starting disks.
export function railsServer({ port, database, setup, env = {} }) {
  return {
    command: `bin/rails ${setup} && bin/rails server -b 127.0.0.1 -p ${port} --pid tmp/pids/playwright-${port}.pid`,
    cwd: '../backend',
    url: `http://127.0.0.1:${port}/games/health`,
    reuseExistingServer: false,
    timeout: 120_000,
    env: {
      RAILS_ENV: 'test',
      DATABASE_URL: `sqlite3:storage/${database}.sqlite3`,
      HANOI_DISKS: '3',
      PLAYWRIGHT_CSRF_PROTECTION: '1',
      RACK_ATTACK_API_LIMIT: '10000',
      RACK_ATTACK_AUTHENTICATION_LIMIT: '10000',
      RACK_ATTACK_LOGIN_EMAIL_LIMIT: '10000',
      ...env,
    },
  }
}

export default defineConfig({
  testDir: './tests',
  snapshotPathTemplate: '{testDir}/Snapshots/{arg}-{platform}{ext}',
  workers: 1,
  use: {
    baseURL: baseURL || 'http://127.0.0.1:3217',
  },
  webServer: baseURL ? undefined : [
    // Predictable, unscrambled boards for most tests.
    railsServer({ port: 3217, database: 'playwright', setup: 'db:prepare', env: { HANOI_SCRAMBLE: 'false' } }),
    // Real random boards for progression.spec.js, reset so the leaderboard starts empty.
    railsServer({ port: 3218, database: 'playwright-random', setup: 'db:schema:load' }),
  ],
})
