import { fileURLToPath } from 'node:url'
import { test, expect } from '@playwright/test'
import { createServer } from 'vite'
import { newPlayer } from './players'

let authState
let authorization

async function registerAndSignIn(browser, request, baseURL, extraHTTPHeaders = {}) {
  const credentials = newPlayer('board')
  const registration = await request.post('/games/api/register', { data: credentials, headers: extraHTTPHeaders })
  expect(registration.status()).toBe(201)
  const apiLogin = await request.post('/games/api/login', { data: credentials, headers: extraHTTPHeaders })
  expect(apiLogin.status()).toBe(200)
  const context = await browser.newContext({ baseURL, extraHTTPHeaders })
  const page = await context.newPage()
  await page.goto('/games/login')
  await page.getByLabel('Email (required)').fill(credentials.email)
  await page.getByLabel('Password (required)').fill(credentials.password)
  await page.getByRole('button', { name: 'Sign in' }).click()
  await expect(page).toHaveURL(/\/games\/?$/)
  const state = await context.storageState()
  await context.close()
  return { state, authorization: `Bearer ${(await apiLogin.json()).token}` }
}

test.beforeAll(async ({ browser, playwright, baseURL }) => {
  const request = await playwright.request.newContext({ baseURL })
  ;({ state: authState, authorization } = await registerAndSignIn(browser, request, baseURL))
  await request.dispose()
})

async function openGame(page, board, player = { state: authState, authorization }) {
  // Keep this suite's requests separate from the API tests' per-IP rate limit.
  await page.context().setExtraHTTPHeaders({ 'X-Forwarded-For': '198.51.100.1' })
  await page.context().addCookies(player.state.cookies)
  const reset = await page.request.post('/games/api/newGame', { headers: { Authorization: player.authorization } })
  expect(reset.status()).toBe(201)
  if (board) await page.route('**/api/now', (route) => route.fulfill({ json: board }))
  await page.goto('/games')
  await expect(page.locator('.hanoi-board')).toBeVisible()
}

test('sign-in and registration show the bank branding on desktop and mobile', async ({ page }) => {
  for (const viewport of [{ width: 1440, height: 900 }, { width: 320, height: 568 }]) {
    await page.setViewportSize(viewport)
    for (const [path, button] of [['/games/login', 'Sign in'], ['/games/register', 'Create account']]) {
      await page.goto(path)
      const logo = page.getByRole('img', { name: 'Acme Bank' })
      await expect(logo).toBeVisible()
      await expect.poll(() => logo.evaluate((image) => image.naturalWidth)).toBeGreaterThan(0)
      await expect(page.locator('.auth-panel')).toHaveCSS('border-top-color', 'rgb(14, 124, 102)')
      await expect(page.getByRole('button', { name: button })).toHaveCSS('background-color', 'rgb(14, 124, 102)')
      expect(await page.evaluate(() => document.documentElement.scrollWidth)).toBeLessThanOrEqual(viewport.width)
    }
  }
})

test('phones centre the logo, titles and menu', async ({ page }) => {
  await openGame(page)
  // Wide enough that anything left or right aligned is visibly off centre.
  await page.setViewportSize({ width: 600, height: 900 })
  // Measures the content itself, since a heading's box spans the whole row.
  const offCentre = (selector) => page.locator(selector).evaluate((element) => {
    const range = document.createRange()
    range.selectNodeContents(element)
    const content = element.matches('img') ? element.getBoundingClientRect() : range.getBoundingClientRect()
    const panel = element.closest('.panel').getBoundingClientRect()
    return Math.abs((content.left + content.right) / 2 - (panel.left + panel.right) / 2)
  })

  for (const selector of ['.brand-logo', 'h1', '.app-navigation']) {
    expect(await offCentre(selector), selector).toBeLessThanOrEqual(2)
  }
  await page.context().clearCookies()
  await page.goto('/games/login')
  for (const selector of ['.brand-logo', 'h1']) {
    expect(await offCentre(selector), `sign-in ${selector}`).toBeLessThanOrEqual(2)
  }
})

test('Log out is beside the logo on wide screens and on Settings on phones, and ends the session', async ({ page }) => {
  await openGame(page)
  const logout = page.getByRole('button', { name: 'Log out' })
  const logo = page.getByRole('img', { name: 'Acme Bank' })

  await page.setViewportSize({ width: 1440, height: 900 })
  const desktopLogo = await logo.boundingBox()
  expect(desktopLogo.x + desktopLogo.width).toBeLessThanOrEqual((await logout.boundingBox()).x)

  // A wide phone, where there is room for the logo to be visibly off centre.
  await page.setViewportSize({ width: 600, height: 900 })
  await expect(logout).toBeHidden()
  const panel = await page.locator('.games-panel').boundingBox()
  const phoneLogo = await logo.boundingBox()
  expect(Math.abs((phoneLogo.x + phoneLogo.width / 2) - (panel.x + panel.width / 2))).toBeLessThanOrEqual(2)

  await page.getByRole('link', { name: 'Settings' }).click()
  await logout.click()
  await expect(page).toHaveURL(/\/login$/)
  await expect(page.getByRole('status')).toHaveText('You have signed out.')
  expect((await page.request.get('/games/api/now')).status()).toBe(401)
})

test('Log out redirects through the Vite development proxy', async ({ page, baseURL }) => {
  const previousBackend = process.env.VITE_BACKEND_URL
  process.env.VITE_BACKEND_URL = baseURL
  let server
  try {
    server = await createServer({
      configFile: fileURLToPath(new URL('../vite.config.js', import.meta.url)),
      logLevel: 'error',
      server: { host: '127.0.0.1', port: 0, strictPort: true },
    })
    await server.listen()
    const proxyURL = `http://127.0.0.1:${server.httpServer.address().port}`
    await page.context().addCookies(authState.cookies)
    await page.goto(`${proxyURL}/games`)
    await page.getByRole('button', { name: 'Log out' }).click()
    await expect(page).toHaveURL(`${proxyURL}/games/login`)
    await expect(page.getByRole('status')).toHaveText('You have signed out.')
    expect((await page.request.get(`${proxyURL}/games/api/now`)).status()).toBe(401)
  } finally {
    if (server) await server.close()
    if (previousBackend === undefined) delete process.env.VITE_BACKEND_URL
    else process.env.VITE_BACKEND_URL = previousBackend
  }
})

for (const count of [3, 64]) {
  test(`renders ${count} disks in bottom-to-top order with the game summary`, async ({ page }) => {
    const disks = Array.from({ length: count }, (_, index) => count - index)
    await openGame(page, {
      disk_count: count,
      rods: { A: disks, B: [], C: [] },
      move_count: '0',
      complete: false,
    })

    await expect(page.getByText('Moves: 0 · Status: In progress')).toBeVisible()
    await expect(page.locator('.hanoi-board [data-rod]')).toHaveCount(3)
    const rendered = page.locator('[data-rod="A"] [data-disk]')
    await expect(rendered).toHaveCount(count)
    expect(await rendered.evaluateAll((elements) => elements.map((element) => Number(element.dataset.disk)))).toEqual(disks)
    expect(Number(await rendered.first().getAttribute('width'))).toBeGreaterThan(Number(await rendered.last().getAttribute('width')))
  })
}

test('preserves loading and completed game summary', async ({ page }) => {
  let release
  const pending = new Promise((resolve) => { release = resolve })
  await page.route('**/api/now', async (route) => {
    await pending
    await route.fulfill({
      json: {
        disk_count: 3,
        rods: { A: [], B: [], C: [3, 2, 1] },
        move_count: '7',
        complete: true,
        points_earned: 22,
        total_score: '22',
      },
    })
  })
  const opened = openGame(page)
  await expect(page.getByText('Loading your game…')).toBeVisible()
  release()
  await opened
  await expect(page.getByText('Moves: 7 · Status: Complete')).toBeVisible()
  await expect(page.getByRole('button', { name: 'Solve' })).toBeDisabled()
})

test('Solve plays one API-recommended move per click and locks during requests', async ({ page }) => {
  await openGame(page)
  let release
  const pending = new Promise((resolve) => { release = resolve })
  await page.route('**/api/solve', async (route) => {
    await pending
    await route.continue()
  }, { times: 1 })
  const solve = page.getByRole('button', { name: 'Solve' })
  const source = page.getByRole('button', { name: /Rod A,/ })
  await source.click()
  await expect(source).toHaveAttribute('aria-pressed', 'true')
  const recommendation = page.waitForResponse('**/api/solve')
  await solve.click()
  await expect(solve).toBeDisabled()
  await expect(source).toBeDisabled()
  await expect(source).toHaveAttribute('aria-pressed', 'false')
  release()
  const suggestion = await (await recommendation).json()
  const next = suggestion.next_move
  await expect(page.getByText('Moves: 5 · Status: In progress')).toBeVisible()
  await expect(page.getByRole('button', { name: new RegExp(`Rod ${next.to}, bottom to top: ${next.disk}`) })).toBeVisible()
  await expect(solve).toBeEnabled()
  await solve.click()
  await expect(page.getByText('Moves: 10 · Status: In progress')).toBeVisible()
})

test('Solve reports failed and stale recommendations without moving a disk', async ({ page }) => {
  await openGame(page)
  const solve = page.getByRole('button', { name: 'Solve' })
  await page.route('**/api/solve', (route) => route.abort(), { times: 1 })
  await solve.click()
  await expect(page.getByRole('status')).toHaveText('Network error while requesting a solution.')
  await expect(solve).toBeEnabled()
  await page.route('**/api/solve', (route) => route.fulfill({
    json: { complete: false, next_move: { disk: 2, from: 'A', to: 'C' } },
  }))
  await solve.click()
  await expect(page.getByRole('status')).toContainText('does not match the board')
  await expect(solve).toBeDisabled()
  await expect(page.getByText('Moves: 0 · Status: In progress')).toBeVisible()
  await expect(page.locator('.hanoi-disk-moving')).toHaveCount(0)
})

test('Solve reaches completion in seven clicks and offers the next level', async ({ page, browser, request, baseURL }) => {
  // Winning changes the player's level, so this test uses its own account.
  const player = await registerAndSignIn(browser, request, baseURL, { 'X-Forwarded-For': '198.51.100.3' })
  await page.emulateMedia({ reducedMotion: 'reduce' })
  await openGame(page, undefined, player)
  const solve = page.getByRole('button', { name: 'Solve' })
  for (let count = 1; count <= 7; count++) {
    await solve.click()
    await expect(page.getByText(`Moves: ${count * 5} · Status: ${count === 7 ? 'Complete' : 'In progress'}`)).toBeVisible()
  }
  const results = page.getByRole('dialog', { name: 'Game complete!' })
  await expect(results.getByRole('button', { name: 'Continue' })).toBeFocused()
  await expect(results.getByText('Points earned: 22')).toBeVisible()
  await results.getByRole('button', { name: 'Continue' }).click()
  await expect(results).toHaveCount(0)
  await expect(page.getByText('Moves: 0 · Status: In progress')).toBeVisible()
  await expect(page.getByRole('button', { name: /Rod A, bottom to top: 4, 3, 2, 1/ })).toBeVisible()
  await expect(solve).toBeEnabled()
})

test('Restart Game confirms before resetting the saved game', async ({ page }) => {
  await page.emulateMedia({ reducedMotion: 'reduce' })
  await openGame(page)
  await page.getByRole('button', { name: 'Solve' }).click()
  await expect(page.getByText('Moves: 5 · Status: In progress')).toBeVisible()

  page.once('dialog', (dialog) => dialog.dismiss())
  await page.getByRole('button', { name: 'Restart Game' }).click()
  await expect(page.getByText('Moves: 5 · Status: In progress')).toBeVisible()

  page.once('dialog', (dialog) => dialog.accept())
  const restarted = page.waitForResponse('**/api/newGame')
  await page.getByRole('button', { name: 'Restart Game' }).click()
  const response = await restarted
  expect(response.status()).toBe(201)
  expect(response.request().headers()['x-csrf-token']).toBe(await page.locator('meta[name="csrf-token"]').getAttribute('content'))
  await expect(page.getByText('Moves: 0 · Status: In progress')).toBeVisible()
  await expect(page.getByRole('status')).toHaveText('Game restarted.')
  await expect(page.getByRole('button', { name: /Rod A, bottom to top: 3, 2, 1/ })).toBeVisible()
  await page.reload()
  await expect(page.getByText('Moves: 0 · Status: In progress')).toBeVisible()
})

test('Restart Game locks controls and refreshes the board after an uncertain response', async ({ page }) => {
  await openGame(page)
  let release
  const pending = new Promise((resolve) => { release = resolve })
  await page.route('**/api/newGame', async (route) => {
    await pending
    await route.fetch()
    await route.abort()
  })
  page.once('dialog', (dialog) => dialog.accept())
  await page.getByRole('button', { name: 'Restart Game' }).click()
  await expect(page.getByRole('button', { name: 'Restart Game' })).toBeDisabled()
  await expect(page.getByRole('button', { name: 'Solve' })).toBeDisabled()
  await expect(page.getByRole('button', { name: /Rod A,/ })).toBeDisabled()
  release()
  await expect(page.getByRole('status')).toContainText('restart outcome was uncertain; the board has been refreshed')
  await expect(page.getByRole('button', { name: 'Restart Game' })).toBeEnabled()
})

test('Restart Game reports an expired session and keeps the board locked', async ({ page }) => {
  await openGame(page)
  await page.route('**/api/newGame', (route) => route.fulfill({ status: 401 }))
  page.once('dialog', (dialog) => dialog.accept())
  await page.getByRole('button', { name: 'Restart Game' }).click()
  await expect(page.getByRole('status')).toContainText('Session expired.')
  await expect(page.getByRole('button', { name: 'Restart Game' })).toBeDisabled()
  await expect(page.getByRole('button', { name: /Rod A,/ })).toBeDisabled()
})

test('Solve reports an expired session and locks the board', async ({ page }) => {
  await openGame(page)
  await page.route('**/api/solve', (route) => route.fulfill({ status: 401 }))
  await page.getByRole('button', { name: 'Solve' }).click()
  await expect(page.getByRole('status')).toContainText('Session expired.')
  await expect(page.getByRole('button', { name: 'Solve' })).toBeDisabled()
  await expect(page.getByRole('button', { name: /Rod A,/ })).toBeDisabled()
})

test('mouse selection, cancellation, and empty-source feedback', async ({ page }) => {
  await openGame(page)
  let moves = 0
  page.on('request', (request) => {
    if (request.url().includes('/api/move/')) moves++
  })
  const a = page.getByRole('button', { name: /Rod A, bottom to top: 3, 2, 1/ })
  const b = page.getByRole('button', { name: /Rod B, bottom to top: empty/ })
  await b.click()
  await expect(page.getByRole('status')).toHaveText('Choose a rod with a disk.')
  await a.click()
  await expect(a).toHaveAttribute('aria-pressed', 'true')
  await a.click()
  await expect(a).toHaveAttribute('aria-pressed', 'false')
  expect(moves).toBe(0)
  await a.click()
  await b.click()
  await expect(page.getByText('Moves: 1 · Status: In progress')).toBeVisible()
  expect(moves).toBe(1)
})

test('the tower and its label form one selectable column', async ({ page }) => {
  await openGame(page)
  const start = page.getByRole('button', { name: /Start.*Rod A/ })
  const spare = page.getByRole('button', { name: /Spare.*Rod B/ })
  await expect(page.getByRole('button', { name: /Goal.*Rod C/ })).toBeVisible()
  await expect(page.locator('.hanoi-board button')).toHaveCount(3)
  await start.locator('svg').click({ position: { x: 10, y: 10 } })
  await expect(start).toHaveAttribute('aria-pressed', 'true')
  await start.getByText('Start').click()
  await expect(start).toHaveAttribute('aria-pressed', 'false')
  await start.locator('svg').click()
  await spare.locator('svg').click()
  await expect(page.getByText('Moves: 1 · Status: In progress')).toBeVisible()
})

test('keyboard selection, cancellation, and move', async ({ page }) => {
  await openGame(page)
  const a = page.getByRole('button', { name: /Rod A, bottom to top: 3, 2, 1/ })
  await a.focus()
  await page.keyboard.press('Enter')
  await expect(a).toHaveAttribute('aria-pressed', 'true')
  await page.keyboard.press('Space')
  await expect(a).toHaveAttribute('aria-pressed', 'false')
  await page.keyboard.press('Space')
  await page.keyboard.press('Tab')
  await page.keyboard.press('Enter')
  await expect(page.getByText('Moves: 1 · Status: In progress')).toBeVisible()
})

test('submits the top disk with CSRF and preserves the board on a real invalid move', async ({ page }) => {
  await openGame(page)
  const token = await page.locator('meta[name="csrf-token"]').getAttribute('content')
  const accepted = page.waitForResponse('**/api/move/1-to-B')
  await page.getByRole('button', { name: /Rod A,/ }).click()
  await page.getByRole('button', { name: /Rod B,/ }).click()
  const response = await accepted
  expect(response.status()).toBe(200)
  expect(response.request().headers()['x-csrf-token']).toBe(token)
  await expect(page.getByText('Moves: 1 · Status: In progress')).toBeVisible()
  await expect(page.getByRole('button', { name: /Rod B, bottom to top: 1/ })).toBeVisible()

  const rejected = page.waitForResponse('**/api/move/2-to-B')
  await page.getByRole('button', { name: /Rod A,/ }).click()
  await page.getByRole('button', { name: /Rod B,/ }).click()
  expect((await rejected).status()).toBe(422)
  await expect(page.getByRole('status')).toHaveText('Move not valid')
  await expect(page.getByText('Moves: 1 · Status: In progress')).toBeVisible()
  await expect(page.getByRole('button', { name: /Rod A, bottom to top: 3, 2/ })).toHaveAttribute('aria-pressed', 'false')
  await expect(page.getByRole('button', { name: /Rod B, bottom to top: 1/ })).toBeVisible()
  await expect(page.locator('.hanoi-disk-moving')).toHaveCount(0)
})

test('locks input during the request and accepted animation', async ({ page }) => {
  await openGame(page)
  let release
  const pending = new Promise((resolve) => { release = resolve })
  await page.route('**/api/move/**', async (route) => {
    await pending
    await route.continue()
  })
  await page.getByRole('button', { name: /Rod A,/ }).click()
  await page.getByRole('button', { name: /Rod B,/ }).click()
  await expect(page.getByRole('button', { name: /Rod A,/ })).toBeDisabled()
  await expect(page.locator('.hanoi-disk-moving')).toHaveCount(0)
  await expect(page.getByText('Moves: 0 · Status: In progress')).toBeVisible()
  release()
  await expect(page.locator('.hanoi-disk-moving')).toHaveCount(1)
  await expect(page.getByRole('button', { name: /Rod C,/ })).toBeDisabled()
  const alignment = await page.locator('.hanoi-disk-moving').evaluate((disk) => {
    const animation = disk.getAnimations()[0]
    animation.pause()
    animation.currentTime = 449
    const moved = disk.getBoundingClientRect()
    const destination = document.querySelector('[data-rod="B"] svg').getBoundingClientRect()
    return Math.abs((moved.left + moved.width / 2) - (destination.left + destination.width / 2))
  })
  expect(alignment).toBeLessThan(2)
  await expect(page.getByText('Moves: 1 · Status: In progress')).toBeVisible()
  await expect(page.locator('.hanoi-disk-moving')).toHaveCount(0)
  await expect(page.getByRole('button', { name: /Rod C,/ })).toBeEnabled()
})

test('reduced motion commits an accepted move without animation', async ({ page }) => {
  await page.emulateMedia({ reducedMotion: 'reduce' })
  await openGame(page)
  await page.getByRole('button', { name: /Rod A,/ }).click()
  await page.getByRole('button', { name: /Rod B,/ }).click()
  await expect(page.getByText('Moves: 1 · Status: In progress')).toBeVisible()
  await expect(page.locator('.hanoi-disk-moving')).toHaveCount(0)
  await expect(page.getByRole('button', { name: /Rod C,/ })).toBeEnabled()
})

test('refreshes authoritative state after a lost response without animating', async ({ page }) => {
  await openGame(page)
  await page.route('**/api/move/**', async (route) => {
    await route.fetch()
    await route.abort()
  })
  await page.getByRole('button', { name: /Rod A,/ }).click()
  await page.getByRole('button', { name: /Rod B,/ }).click()
  await expect(page.getByRole('status')).toContainText('Network error.')
  await expect(page.getByRole('status')).toContainText('board has been refreshed')
  await expect(page.getByText('Moves: 1 · Status: In progress')).toBeVisible()
  await expect(page.locator('.hanoi-disk-moving')).toHaveCount(0)
  await expect(page.getByRole('button', { name: /Rod C,/ })).toBeEnabled()
})

test('locks the board if a network error and refresh both fail', async ({ page }) => {
  await openGame(page)
  await page.route('**/api/move/**', (route) => route.abort())
  await page.route('**/api/now', (route) => route.abort())
  await page.getByRole('button', { name: /Rod A,/ }).click()
  await page.getByRole('button', { name: /Rod B,/ }).click()
  await expect(page.getByRole('status')).toContainText('Network error.')
  await expect(page.getByRole('status')).toContainText('Reload the page before playing again.')
  await expect(page.locator('.hanoi-disk-moving')).toHaveCount(0)
  await expect(page.getByRole('button', { name: /Rod A,/ })).toBeDisabled()
  await expect(page.getByText('Moves: 0 · Status: In progress')).toBeVisible()
})

test('reports expired sessions and unexpected server errors distinctly', async ({ page }) => {
  await openGame(page)
  await page.route('**/api/move/**', (route) => route.fulfill({ status: 500 }))
  await page.getByRole('button', { name: /Rod A,/ }).click()
  await page.getByRole('button', { name: /Rod B,/ }).click()
  await expect(page.getByRole('status')).toContainText('Move request failed.')
  await expect(page.getByRole('status')).toContainText('board has been refreshed')
  await page.unroute('**/api/move/**')
  await page.route('**/api/move/**', (route) => route.fulfill({ status: 401 }))
  await page.getByRole('button', { name: /Rod A,/ }).click()
  await page.getByRole('button', { name: /Rod B,/ }).click()
  await expect(page.getByRole('status')).toContainText('Session expired.')
  await expect(page.locator('.hanoi-disk-moving')).toHaveCount(0)
  await expect(page.getByRole('button', { name: /Rod A,/ })).toBeDisabled()
})

test('exposes rod state, visible tab focus, and polite toast announcements', async ({ page }) => {
  await openGame(page)
  await page.keyboard.press('Tab')
  await expect(page.getByRole('button', { name: 'Log out' })).toBeFocused()
  await page.keyboard.press('Tab')
  await expect(page.getByRole('link', { name: 'Game', exact: true })).toBeFocused()
  await page.keyboard.press('Tab')
  await expect(page.getByRole('link', { name: 'Leaderboard' })).toBeFocused()
  await page.keyboard.press('Tab')
  await expect(page.getByRole('link', { name: 'Settings' })).toBeFocused()
  await page.keyboard.press('Tab')
  await expect(page.getByRole('button', { name: 'Solve' })).toBeFocused()
  await page.keyboard.press('Tab')
  await expect(page.getByRole('button', { name: 'Restart Game' })).toBeFocused()
  await page.keyboard.press('Tab')
  const a = page.getByRole('button', { name: /Rod A, bottom to top: 3, 2, 1/ })
  await expect(a).toBeFocused()
  expect(await a.evaluate((element) => getComputedStyle(element).outlineStyle)).not.toBe('none')
  await page.keyboard.press('Enter')
  await expect(a).toHaveAttribute('aria-pressed', 'true')
  await page.keyboard.press('Space')
  await expect(a).toHaveAttribute('aria-pressed', 'false')
  await page.keyboard.press('Tab')
  await expect(page.getByRole('button', { name: /Rod B, bottom to top: empty/ })).toBeFocused()
  await page.keyboard.press('Space')
  const status = page.getByRole('status')
  await expect(status).toHaveText('Choose a rod with a disk.')
  await expect(status).toHaveAttribute('aria-atomic', 'true')
  await expect(page.getByRole('button', { name: /Rod B,/ })).toBeFocused()
})

test('uses most of the available desktop width without horizontal overflow', async ({ page }) => {
  await openGame(page)
  for (const width of [1440, 1920]) {
    await page.setViewportSize({ width, height: 900 })
    const panel = await page.locator('.games-panel').boundingBox()
    expect(panel.width).toBeGreaterThanOrEqual(width * 0.9)
    expect(await page.evaluate(() => document.documentElement.scrollWidth)).toBeLessThanOrEqual(width)
  }
})

test.describe('touch', () => {
  test.use({ hasTouch: true })

  test('fits and remains usable across desktop, tablet and phone rotation', async ({ page }) => {
    await openGame(page)
    for (const viewport of [
      { width: 1440, height: 900 },
      { width: 1200, height: 800 },
      { width: 1199, height: 800 },
      { width: 768, height: 1024 },
      { width: 1024, height: 768 },
      { width: 320, height: 568 },
      { width: 568, height: 320 },
      { width: 375, height: 812 },
      { width: 812, height: 375 },
    ]) {
      await page.setViewportSize(viewport)
      expect(await page.evaluate(() => document.documentElement.scrollWidth)).toBeLessThanOrEqual(viewport.width)
      await expect(page.locator('.hanoi-board')).toBeVisible()
      const controls = await page.locator('.game-controls').boundingBox()
      const board = await page.locator('.hanoi-board').boundingBox()
      if (viewport.width < 1200 && viewport.width > viewport.height) {
        expect(controls.x + controls.width).toBeLessThanOrEqual(board.x)
      } else {
        expect(controls.y + controls.height).toBeLessThanOrEqual(board.y)
      }
      for (const rod of ['A', 'B', 'C']) {
        const button = page.getByRole('button', { name: new RegExp(`Rod ${rod},`) })
        await expect(button).toBeVisible()
        const box = await button.boundingBox()
        expect(box.width).toBeGreaterThanOrEqual(44)
        expect(box.height).toBeGreaterThanOrEqual(44)
        expect(box.x).toBeGreaterThanOrEqual(0)
        expect(box.x + box.width).toBeLessThanOrEqual(viewport.width)
      }
      const source = page.getByRole('button', { name: /Rod A,/ })
      await source.tap()
      await expect(source).toHaveAttribute('aria-pressed', 'true')
      await source.tap()
      await expect(source).toHaveAttribute('aria-pressed', 'false')
    }
  })

  test('tapping a source twice cancels; tapping another rod moves', async ({ page }) => {
    await openGame(page)
    let moves = 0
    page.on('request', (request) => {
      if (request.url().includes('/api/move/')) moves++
    })
    const a = page.getByRole('button', { name: /Rod A, bottom to top: 3, 2, 1/ })
    const b = page.getByRole('button', { name: /Rod B, bottom to top: empty/ })
    await a.tap()
    await expect(a).toHaveAttribute('aria-pressed', 'true')
    await a.tap()
    await expect(a).toHaveAttribute('aria-pressed', 'false')
    expect(moves).toBe(0)
    await a.tap()
    await b.tap()
    await expect(page.getByText('Moves: 1 · Status: In progress')).toBeVisible()
    expect(moves).toBe(1)
  })
})
