import { defineConfig } from '@playwright/test'

const baseURL = process.env.PLAYWRIGHT_BASE_URL

export default defineConfig({
  testDir: './tests',
  snapshotPathTemplate: '{testDir}/Snapshots/{arg}-{platform}{ext}',
  workers: 1,
  use: {
    baseURL: baseURL || 'http://127.0.0.1:3217',
  },
  webServer: baseURL ? undefined : {
    command: 'bin/rails db:prepare && bin/rails server -b 127.0.0.1 -p 3217 --pid tmp/pids/playwright-server.pid',
    cwd: '../backend',
    url: 'http://127.0.0.1:3217/health',
    reuseExistingServer: false,
    timeout: 120_000,
    env: {
      RAILS_ENV: 'test',
      DATABASE_URL: 'sqlite3:storage/playwright.sqlite3',
      HANOI_DISKS: '3',
      PLAYWRIGHT_CSRF_PROTECTION: '1',
    },
  },
})
