import { fileURLToPath } from 'node:url'
import { test, expect } from '@playwright/test'
import { createServer } from 'vite'
import { newPlayer } from './players'
import { videoOptions } from './video'

test('language settings work on a phone through the development proxy', async ({ page, request, baseURL }) => {
  const credentials = newPlayer('settings')
  expect((await request.post('/games/api/register', {
    data: credentials,
    headers: { 'X-Forwarded-For': '198.51.100.39' },
  })).status()).toBe(201)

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
    await page.setViewportSize({ width: 320, height: 568 })
    await page.goto(`${proxyURL}/games/login`)
    await page.getByLabel('Email (required)').fill(credentials.email)
    await page.getByLabel('Password (required)').fill(credentials.password)
    await page.getByRole('button', { name: 'Sign in' }).click()
    await page.getByRole('link', { name: 'Settings' }).click()
    await page.getByRole('radio', { name: 'Español' }).check()
    await page.getByRole('button', { name: 'Save', exact: true }).click()
    await expect(page.getByRole('status')).toHaveText('Idioma guardado.')
    await expect(page.getByRole('radio', { name: 'Español' })).toBeChecked()
    expect(await page.evaluate(() => document.documentElement.scrollWidth)).toBeLessThanOrEqual(320)
    await page.goto(`${baseURL}/games`)
    await expect(page.locator('html')).toHaveAttribute('lang', 'es')
    await expect(page.getByRole('heading', { name: 'Torres de Hanói' })).toBeVisible()
    await expect(page.getByRole('region', { name: 'Juego de las Torres de Hanói' })).toBeVisible()
    await expect(page.getByRole('button', { name: 'Resolver' })).toBeVisible()
    await page.getByRole('link', { name: 'Configuración' }).click()
    await page.getByRole('radio', { name: 'English' }).check()
    await page.getByRole('button', { name: 'Guardar', exact: true }).click()
    await expect(page.getByRole('status')).toHaveText('Language saved.')
    await page.getByRole('link', { name: 'Game' }).click()
    await expect(page.locator('html')).toHaveAttribute('lang', 'en')
    await expect(page.getByRole('region', { name: 'Tower of Hanoi game' })).toBeVisible()
    await expect(page.getByRole('button', { name: 'Solve' })).toBeVisible()
  } finally {
    if (server) await server.close()
    if (previousBackend === undefined) delete process.env.VITE_BACKEND_URL
    else process.env.VITE_BACKEND_URL = previousBackend
  }
})

test('browser detection and account choices persist across devices and sign-ins', async ({ browser, request, baseURL }, testInfo) => {
  const credentials = newPlayer('devices')
  expect((await request.post('/games/api/register', {
    data: credentials,
    headers: { 'X-Forwarded-For': '198.51.100.40' },
  })).status()).toBe(201)
  const firstDevice = await browser.newContext({ baseURL, locale: 'es-MX', extraHTTPHeaders: { 'X-Forwarded-For': '198.51.100.40' }, ...videoOptions(testInfo) })
  const secondDevice = await browser.newContext({ baseURL, locale: 'en-US', extraHTTPHeaders: { 'X-Forwarded-For': '198.51.100.41' }, ...videoOptions(testInfo) })
  try {
    const first = await firstDevice.newPage()
    await first.goto('/games/login')
    await expect(first.locator('html')).toHaveAttribute('lang', 'es')
    await first.getByLabel('Correo electrónico (obligatorio)').fill(credentials.email)
    await first.getByLabel('Contraseña (obligatoria)').fill(credentials.password)
    await first.getByRole('button', { name: 'Iniciar sesión' }).click()
    await expect(first.getByRole('region', { name: 'Juego de las Torres de Hanói' })).toBeVisible()
    await first.getByRole('link', { name: 'Configuración' }).click()
    await first.getByRole('radio', { name: 'English' }).check()
    await first.getByRole('button', { name: 'Guardar', exact: true }).click()
    await expect(first.locator('html')).toHaveAttribute('lang', 'en')
    await first.reload()
    await expect(first.getByRole('radio', { name: 'English' })).toBeChecked()
    await first.getByRole('link', { name: 'Game' }).click()
    await first.getByRole('button', { name: 'Log out' }).click()
    await expect(first.locator('html')).toHaveAttribute('lang', 'es')
    await expect(first.getByRole('status')).toHaveText('Cerraste sesión.')

    const second = await secondDevice.newPage()
    await second.goto('/games/login')
    await second.getByLabel('Email (required)').fill(credentials.email)
    await second.getByLabel('Password (required)').fill(credentials.password)
    await second.getByRole('button', { name: 'Sign in' }).click()
    await expect(second.getByRole('region', { name: 'Tower of Hanoi game' })).toBeVisible()
    await second.getByRole('link', { name: 'Settings' }).click()
    await second.getByRole('radio', { name: 'Español' }).check()
    await second.getByRole('button', { name: 'Save', exact: true }).click()
    await expect(second.locator('html')).toHaveAttribute('lang', 'es')
    await second.reload()
    await expect(second.getByRole('radio', { name: 'Español' })).toBeChecked()
    await second.getByRole('link', { name: 'Juego' }).click()
    await second.getByRole('button', { name: 'Cerrar sesión' }).click()
    await expect(second.locator('html')).toHaveAttribute('lang', 'en')
    await second.getByLabel('Email (required)').fill(credentials.email)
    await second.getByLabel('Password (required)').fill(credentials.password)
    await second.getByRole('button', { name: 'Sign in' }).click()
    await expect(second.getByRole('region', { name: 'Juego de las Torres de Hanói' })).toBeVisible()

    await first.getByLabel('Correo electrónico (obligatorio)').fill(credentials.email)
    await first.getByLabel('Contraseña (obligatoria)').fill(credentials.password)
    await first.getByRole('button', { name: 'Iniciar sesión' }).click()
    await expect(first.getByRole('region', { name: 'Juego de las Torres de Hanói' })).toBeVisible()
  } finally {
    await firstDevice.close()
    await secondDevice.close()
  }
})

test('unsupported browser language falls back to English', async ({ browser, baseURL }, testInfo) => {
  const context = await browser.newContext({ baseURL, locale: 'fr-FR', ...videoOptions(testInfo) })
  try {
    const page = await context.newPage()
    await page.goto('/games/login')
    await expect(page.locator('html')).toHaveAttribute('lang', 'en')
    await expect(page.getByRole('heading', { name: 'Sign in' })).toBeVisible()
  } finally {
    await context.close()
  }
})

for (const language of [
  {
    locale: 'en-US',
    lang: 'en',
    email: 'Email (required)',
    password: 'Password (required)',
    registerPassword: 'Password (required, at least 12 characters)',
    nickname: 'Public nickname',
    signIn: 'Sign in',
    register: 'Create account',
    duplicate: 'Email has already been taken',
    settings: 'Settings',
    save: 'Save',
    choice: 'English',
    game: 'Game',
    start: /Start, Rod A/,
    spare: /Spare, Rod B/,
    moved: /Spare, Rod B, bottom to top: 1/,
    invalid: 'Move not valid',
    status: 'Status',
  },
  {
    locale: 'es-CO',
    lang: 'es',
    email: 'Correo electrónico (obligatorio)',
    password: 'Contraseña (obligatoria)',
    registerPassword: 'Contraseña (obligatoria, mínimo 12 caracteres)',
    nickname: 'Apodo público',
    signIn: 'Iniciar sesión',
    register: 'Crear cuenta',
    duplicate: 'Correo electrónico ya está registrado',
    settings: 'Configuración',
    save: 'Guardar',
    choice: 'Español',
    game: 'Juego',
    start: /Inicio, varilla A/,
    spare: /Auxiliar, varilla B/,
    moved: /Auxiliar, varilla B, de abajo hacia arriba: 1/,
    invalid: 'Movimiento no válido',
    status: 'Estado',
  },
]) {
  for (const width of [320, 1440]) {
    test(`${language.lang} authentication, settings and game fit at ${width}px`, async ({ browser, request, baseURL }, testInfo) => {
      const credentials = newPlayer('layout')
      expect((await request.post('/games/api/register', {
        data: credentials,
        headers: { 'X-Forwarded-For': `198.51.100.${width === 320 ? 50 : 51}` },
      })).status()).toBe(201)
      const context = await browser.newContext({
        baseURL,
        locale: language.locale,
        viewport: { width, height: 900 },
        extraHTTPHeaders: { 'X-Forwarded-For': `198.51.100.${width === 320 ? 50 : 51}` },
        ...videoOptions(testInfo),
      })
      try {
        const page = await context.newPage()
        const fits = async () => {
          expect(await page.evaluate(() => document.documentElement.scrollWidth)).toBeLessThanOrEqual(width)
        }

        await page.goto('/games/register')
        await expect(page.locator('html')).toHaveAttribute('lang', language.lang)
        await page.getByLabel(language.email).fill(credentials.email)
        await page.getByLabel(language.registerPassword).fill(credentials.password)
        await page.getByLabel(language.nickname).fill(newPlayer('other').nickname)
        await page.getByRole('button', { name: language.register }).click()
        await expect(page.getByRole('alert')).toContainText(language.duplicate)
        await fits()

        await page.goto('/games/login')
        await page.getByLabel(language.email).fill(credentials.email)
        await page.getByLabel(language.password).fill(credentials.password)
        await fits()
        await page.getByRole('button', { name: language.signIn }).click()
        await page.getByRole('link', { name: language.settings }).click()
        const option = page.getByRole('radio', { name: language.choice })
        await option.focus()
        await page.keyboard.press('Space')
        await expect(option).toBeChecked()
        await fits()
        await page.getByRole('button', { name: language.save, exact: true }).click()
        await page.getByRole('link', { name: language.game, exact: true }).click()
        await fits()
        await expect(page.locator('.game-stat-status .game-stat-label')).toHaveText(`${language.status}:`)

        await page.getByRole('button', { name: language.start }).click()
        await page.getByRole('button', { name: language.spare }).click()
        await expect(page.getByRole('button', { name: language.moved })).toBeVisible()
        await page.getByRole('button', { name: language.start }).click()
        await page.getByRole('button', { name: language.spare }).click()
        await expect(page.getByRole('status')).toHaveText(language.invalid)
        await fits()
      } finally {
        await context.close()
      }
    })
  }
}
