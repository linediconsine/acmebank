import { expect, test } from '@playwright/test'
import { newPlayer } from './players'
import { videoOptions } from './video'

// Runs against the server with real random boards (see playwright.config.js).
const baseURL = process.env.PLAYWRIGHT_BASE_URL || 'http://127.0.0.1:3218'
test.use({ baseURL })

const languages = [
  {
    locale: 'en-US', width: 1440, ip: '198.51.100.60',
    email: 'Email (required)', password: 'Password (required)', registerPassword: 'Password (required, at least 12 characters)',
    nickname: 'Public nickname', createAccount: 'Create account', signIn: 'Sign in', logOut: 'Log out',
    solve: 'Solve', restart: 'Restart Game', rodA: 'Rod A', complete: 'Game complete!', earned: 'Points earned: 22',
    total: (points) => `Total points: ${points}`, continueLabel: 'Continue', leaderboardLink: 'Leaderboard',
    settings: 'Settings', visible: 'Show me on the leaderboard', saveProfile: 'Save profile', saved: 'Profile saved.',
    reducedMotion: 'no-preference',
  },
  {
    locale: 'es-MX', width: 320, ip: '198.51.100.61',
    email: 'Correo electrónico (obligatorio)', password: 'Contraseña (obligatoria)',
    registerPassword: 'Contraseña (obligatoria, mínimo 12 caracteres)', nickname: 'Apodo público',
    createAccount: 'Crear cuenta', signIn: 'Iniciar sesión', logOut: 'Cerrar sesión', solve: 'Resolver',
    restart: 'Reiniciar juego', rodA: 'varilla A', complete: '¡Juego completado!', earned: 'Puntos ganados: 22',
    total: (points) => `Puntos totales: ${points}`, continueLabel: 'Continuar', leaderboardLink: 'Clasificación',
    settings: 'Configuración', visible: 'Mostrarme en la clasificación', saveProfile: 'Guardar perfil', saved: 'Perfil guardado.',
    reducedMotion: 'reduce',
  },
]

async function disksOnBoard(page) {
  return page.locator('.hanoi-board [data-disk]').count()
}

// The Solve button plays the best move, but each one counts as five, so a board
// finished only with Solve earns floor(110 / 5) = 22 points.
async function solveBoard(page, language) {
  const solve = page.getByRole('button', { name: language.solve })
  const results = page.getByRole('dialog', { name: language.complete })
  for (let clicks = 0; clicks < 40 && !(await results.isVisible()); clicks++) {
    await solve.click()
    await expect.poll(async () => (await results.isVisible()) || solve.isEnabled()).toBe(true)
  }
  await expect(results.getByRole('button', { name: language.continueLabel })).toBeFocused()
}

async function signIn(page, player, language) {
  await page.goto('/games/login')
  await page.getByLabel(language.email).fill(player.email)
  await page.getByLabel(language.password).fill(player.password)
  await page.getByRole('button', { name: language.signIn }).click()
}

for (const language of languages) {
  test(`${language.locale}: register, win, continue and manage the leaderboard at ${language.width}px`, async ({ browser }, testInfo) => {
    const contextOptions = {
      baseURL,
      locale: language.locale,
      viewport: { width: language.width, height: 800 },
      reducedMotion: language.reducedMotion,
      extraHTTPHeaders: { 'X-Forwarded-For': language.ip },
      ...videoOptions(testInfo),
    }
    const context = await browser.newContext(contextOptions)
    const otherDevice = await browser.newContext(contextOptions)
    const player = newPlayer('winner')
    try {
      const page = await context.newPage()
      const fitsWidth = async () => {
        expect(await page.evaluate(() => document.documentElement.scrollWidth)).toBeLessThanOrEqual(language.width)
      }

      await page.goto('/games/register')
      await page.getByLabel(language.email).fill(player.email)
      await page.getByLabel(language.registerPassword).fill(player.password)
      await page.getByLabel(language.nickname).fill(player.nickname)
      await expect(page.getByRole('checkbox', { name: language.visible })).toBeChecked()
      await fitsWidth()
      await page.getByRole('button', { name: language.createAccount }).click()
      await signIn(page, player, language)

      // A random board: three disks, never all of them stacked on the first rod.
      await expect(page.locator('.hanoi-board')).toBeVisible()
      expect(await disksOnBoard(page)).toBe(3)
      await expect(page.getByRole('button', { name: new RegExp(`${language.rodA}.*3, 2, 1`) })).toHaveCount(0)
      page.once('dialog', (dialog) => dialog.accept())
      await page.getByRole('button', { name: language.restart }).click()
      await expect(page.getByRole('status')).not.toBeEmpty()
      expect(await disksOnBoard(page)).toBe(3)

      await solveBoard(page, language)
      await expect(page.getByText(language.earned)).toBeVisible()
      await expect(page.getByText(language.total(22))).toBeVisible()
      await expect(page.getByRole('rowheader', { name: player.nickname })).toBeVisible()
      await fitsWidth()
      // The results cover the whole page and only Continue leaves them.
      const results = page.getByRole('dialog', { name: language.complete })
      await expect.poll(() => results.boundingBox()).toEqual({ x: 0, y: 0, width: language.width, height: 800 })
      await page.keyboard.press('Escape')
      await page.keyboard.press('Escape')
      await expect(results).toBeVisible()

      // The result is still there after reloading, then Continue adds a disk.
      await page.reload()
      await expect(page.getByText(language.earned)).toBeVisible()
      await page.getByRole('button', { name: language.continueLabel }).focus()
      await page.keyboard.press('Enter')
      await expect(results).toHaveCount(0)
      await expect.poll(() => disksOnBoard(page)).toBe(4)

      const second = await otherDevice.newPage()
      await signIn(second, player, language)
      await expect.poll(() => disksOnBoard(second)).toBe(4)

      await page.getByRole('link', { name: language.settings }).click()
      await page.getByRole('checkbox', { name: language.visible }).uncheck()
      await page.getByRole('button', { name: language.saveProfile }).click()
      await expect(page.getByRole('status')).toHaveText(language.saved)
      await fitsWidth()
      await page.getByRole('link', { name: language.leaderboardLink }).click()
      await expect(page.getByRole('table').or(page.getByText(/leaderboard yet|en la clasificación\./))).toBeVisible()
      await expect(page.getByRole('rowheader', { name: player.nickname })).toHaveCount(0)
      await fitsWidth()
    } finally {
      await context.close()
      await otherDevice.close()
    }
  })
}
