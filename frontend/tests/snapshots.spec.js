import { randomUUID } from 'node:crypto'
import { expect, test } from '@playwright/test'
import { videoOptions } from './video'

let storageState

test.beforeAll(async ({ browser, playwright, baseURL }) => {
  const credentials = {
    email: `snapshots-${randomUUID()}@example.test`,
    password: 'a secure test password',
  }
  const request = await playwright.request.newContext({ baseURL })
  expect((await request.post('/api/register', { data: credentials })).status()).toBe(201)
  await request.dispose()

  const context = await browser.newContext({ baseURL })
  const page = await context.newPage()
  await page.goto('/login')
  await page.getByLabel('Email (required)').fill(credentials.email)
  await page.getByLabel('Password (required)').fill(credentials.password)
  await page.getByRole('button', { name: 'Sign in' }).click()
  await expect(page).toHaveURL(/\/games$/)
  storageState = await context.storageState()
  await context.close()
})

const profiles = [
  ['desktop-landscape', { viewport: { width: 1440, height: 900 } }],
  ['desktop-portrait', { viewport: { width: 900, height: 1440 } }],
  ['tablet-portrait', { viewport: { width: 810, height: 1080 }, isMobile: true, hasTouch: true }],
  ['tablet-landscape', { viewport: { width: 1080, height: 810 }, isMobile: true, hasTouch: true }],
  ['smartphone-portrait', { viewport: { width: 390, height: 844 }, isMobile: true, hasTouch: true }],
  ['smartphone-landscape', { viewport: { width: 844, height: 390 }, isMobile: true, hasTouch: true }],
]

for (const [name, profile] of profiles) {
  test(`board snapshot: ${name}`, async ({ browser, baseURL }, testInfo) => {
    const context = await browser.newContext({
      ...profile,
      baseURL,
      storageState,
      // Keep snapshot requests separate from other suites' per-IP rate limits.
      extraHTTPHeaders: { 'X-Forwarded-For': '198.51.100.2' },
      ...videoOptions(testInfo),
    })
    try {
      const page = await context.newPage()
      await page.goto('/games')
      await expect(page.locator('.hanoi-board')).toBeVisible()
      await expect(page.getByRole('button', { name: 'Solve' })).toBeVisible()
      expect(await page.evaluate(() => document.documentElement.scrollWidth)).toBeLessThanOrEqual(page.viewportSize().width)
      await expect(page).toHaveScreenshot(`${name}.png`, { fullPage: true, scale: 'device' })
    } finally {
      await context.close()
    }
  })
}
