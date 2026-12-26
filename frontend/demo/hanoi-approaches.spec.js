import { fileURLToPath } from 'node:url'
import { test, expect } from '@playwright/test'
import { newPlayer } from '../tests/players'

const VIDEO = fileURLToPath(new URL('../videos/hanoi-10-disks.webm', import.meta.url))
const SIZE = { width: 1280, height: 720 }
const DISKS = 10
const FAST_MOVE_MS = 30

// The moves that carry the `count` smallest disks from one rod to another.
function tower(count, from, to) {
  if (count === 0) return []
  const spare = 'ABC'.replace(from, '').replace(to, '')
  return [...tower(count - 1, from, spare), [from, to], ...tower(count - 1, spare, to)]
}

const smaller = (from, to, text) => ({ text, moves: tower(DISKS - 1, from, to) })
const largest = (from, to, text) => ({ text, moves: [[from, to]], largest: true })

const APPROACHES = [
  {
    name: 'Direct approach',
    path: 'The largest disk moves once: A → C',
    total: 1023,
    phases: [
      smaller('A', 'B', 'Move disks 1–9 out of the way, onto the spare rod B'),
      largest('A', 'C', 'Move disk 10 straight to the goal: A → C'),
      smaller('B', 'C', 'Bring disks 1–9 from B on top of disk 10'),
    ],
  },
  {
    name: 'Indirect approach',
    path: 'The largest disk moves twice: A → B → C',
    total: 1535,
    phases: [
      smaller('A', 'C', 'Move disks 1–9 onto the goal rod C, clearing rod B'),
      largest('A', 'B', 'Move disk 10 to the spare rod first: A → B'),
      smaller('C', 'A', 'Move disks 1–9 all the way back to A, clearing rod C'),
      largest('B', 'C', 'Move disk 10 to the goal: B → C'),
      smaller('A', 'C', 'Bring disks 1–9 from A on top of disk 10'),
    ],
  },
]

async function signIn(browser, request, baseURL) {
  const player = newPlayer('demo')
  expect((await request.post('/games/api/register', { data: player })).status()).toBe(201)
  const context = await browser.newContext({ baseURL })
  const page = await context.newPage()
  await page.goto('/games/login')
  await page.getByLabel('Email (required)').fill(player.email)
  await page.getByLabel('Password (required)').fill(player.password)
  await page.getByRole('button', { name: 'Sign in' }).click()
  await expect(page).toHaveURL(/\/games\/?$/)
  const { cookies } = await context.storageState()
  await context.close()
  return cookies
}

async function showCard(page, html, duration) {
  await page.setContent(`
    <style>
      body { margin: 0; height: 100vh; display: grid; place-content: center; justify-items: center; gap: 24px;
             background: #12263a; color: white; font-family: system-ui, sans-serif; text-align: center; }
      h1 { margin: 0; font-size: 52px; color: #f2b134; }
      p { margin: 0; font-size: 28px; }
      table { border-collapse: collapse; font-size: 28px; }
      th, td { padding: 12px 32px; border-bottom: 1px solid #ffffff40; }
    </style>${html}`)
  await page.waitForTimeout(duration)
}

async function openBoard(page, approach) {
  await page.goto('/games')
  await expect(page.locator('.hanoi-board')).toBeVisible()
  await page.addStyleTag({
    content: `
      .page-heading, .page-heading + nav, .hanoi-feedback, .game-control-actions { display: none !important; }
      main.games-panel { box-sizing: border-box; width: 960px; max-width: none; margin: 8px auto; padding: 8px 16px; }
      .hanoi-disk[data-disk="${DISKS}"] { fill: #d64545; }
      /* Above the moving column, which the app raises to z-index 1. */
      #demo-caption { position: fixed; z-index: 10; inset: auto 0 0 0; padding: 12px 32px; background: #12263a; color: white;
                      font: 28px/1.4 system-ui, sans-serif; font-variant-numeric: tabular-nums; text-align: center; }
      #demo-caption strong { color: #f2b134; }
    `,
  })
  await page.evaluate(({ name, path }) => {
    const caption = document.createElement('div')
    caption.id = 'demo-caption'
    caption.innerHTML = `<div><strong>${name}</strong> · ${path}</div><div id="demo-step"></div><div id="demo-count"></div>`
    document.body.append(caption)
  }, approach)

  // The caption must not hide any part of the board, once its three lines are filled in.
  await page.locator('#demo-caption div').evaluateAll((lines) => lines.forEach((line) => { line.textContent ||= '…' }))
  const board = await page.locator('.hanoi-board').boundingBox()
  const caption = await page.locator('#demo-caption').boundingBox()
  expect(board.y + board.height).toBeLessThanOrEqual(caption.y)
}

// One animated move, slow enough to follow.
async function slowMove(page, [from, to], done) {
  const moves = page.locator('.game-stat strong').first()
  await page.emulateMedia({ reducedMotion: 'no-preference' })
  await page.locator(`[data-rod="${from}"]`).click()
  await page.waitForTimeout(150)
  await page.locator(`[data-rod="${to}"]`).click()
  await expect(moves).toHaveText(String(done))
}

// Clicks through the moves inside the page. Turning motion off makes the app
// skip its animation, while every move still goes through the server.
async function fastMoves(page, moves, progress) {
  await page.emulateMedia({ reducedMotion: 'reduce' })
  await page.evaluate(async ({ moves, progress, delay }) => {
    const rod = (name) => document.querySelector(`[data-rod="${name}"]`)
    const moveCount = () => Number(document.querySelector('.game-stat strong').textContent)
    const until = (ready) => new Promise((resolve, reject) => {
      if (ready()) return resolve()
      const observer = new MutationObserver(() => {
        if (!ready()) return
        observer.disconnect()
        clearTimeout(timeout)
        resolve()
      })
      const timeout = setTimeout(() => {
        observer.disconnect()
        reject(new Error(`Stuck after ${moveCount()} moves`))
      }, 5000)
      observer.observe(document.body, { subtree: true, childList: true, attributes: true, characterData: true })
    })

    for (const [index, [from, to]] of moves.entries()) {
      const pause = new Promise((resolve) => setTimeout(resolve, delay))
      const expected = moveCount() + 1
      rod(from).click()
      await until(() => rod(from).getAttribute('aria-pressed') === 'true')
      rod(to).click()
      await until(() => moveCount() === expected && !rod(from).disabled)
      document.querySelector('#demo-count').textContent =
        `This step: ${progress.offset + index + 1} of ${progress.size} moves · Largest disk has moved ${progress.largestMoves}×`
      await pause
    }
  }, { moves, progress, delay: FAST_MOVE_MS })
}

// Plays one full solution and returns the points the app awards for it.
async function play(page, approach, slowStart) {
  await openBoard(page, approach)
  let done = 0
  let largestMoves = 0

  for (const [index, phase] of approach.phases.entries()) {
    const size = phase.moves.length
    const count = (step) => page.locator('#demo-count').evaluate((element, text) => { element.textContent = text },
      `This step: ${step} of ${size} ${size === 1 ? 'move' : 'moves'} · Largest disk has moved ${largestMoves}×`)
    await page.locator('#demo-step').evaluate((element, text) => { element.textContent = text },
      `Step ${index + 1} of ${approach.phases.length}: ${phase.text}`)
    await count(0)
    await page.waitForTimeout(2000)

    if (phase.largest) {
      await slowMove(page, phase.moves[0], ++done)
      largestMoves++
      await count(1)
      await page.waitForTimeout(1500)
      continue
    }

    // Show the opening moves one at a time, and animate the very last move.
    const opening = slowStart && index === 0 ? 7 : 0
    const ending = index === approach.phases.length - 1 ? 1 : 0
    for (let step = 0; step < opening; step++) {
      await slowMove(page, phase.moves[step], ++done)
      await count(step + 1)
    }
    const bulk = phase.moves.slice(opening, size - ending)
    await fastMoves(page, bulk, { offset: opening, size, largestMoves })
    done += bulk.length
    if (ending) {
      await slowMove(page, phase.moves.at(-1), ++done)
    }
  }

  expect(done).toBe(approach.total)
  const results = page.getByRole('dialog')
  await expect(results).toBeVisible()
  await expect(page.locator('.game-stat strong').first()).toHaveText(String(approach.total))
  const points = await page.locator('.game-results-points').textContent()
  await page.waitForTimeout(3000)
  return Number(points.match(/\d+/)[0])
}

test('solves 10 disks with the direct and indirect approaches', async ({ browser, request, baseURL }) => {
  const players = [await signIn(browser, request, baseURL), await signIn(browser, request, baseURL)]
  const context = await browser.newContext({
    baseURL,
    viewport: SIZE,
    bypassCSP: true,
    recordVideo: { dir: test.info().outputPath('videos'), size: SIZE },
  })
  const page = await context.newPage()

  await showCard(page, `
    <h1>Tower of Hanoi: 10 disks</h1>
    <p>Move the whole tower from rod A to rod C, one disk at a time,<br>never placing a larger disk on a smaller one.</p>
    <p>Two ways to do it: <strong>direct</strong> and <strong>indirect</strong>.<br>The difference is the path of the largest disk (shown in red).</p>
  `, 6000)

  const points = []
  for (const [index, approach] of APPROACHES.entries()) {
    await showCard(page, `<h1>${index + 1}. ${approach.name}</h1><p>${approach.path}</p>`, 3000)
    await context.clearCookies()
    await context.addCookies(players[index])
    points.push(await play(page, approach, index === 0))
  }

  await showCard(page, `
    <h1>Direct wins</h1>
    <table>
      <tr><th></th><th>Direct</th><th>Indirect</th></tr>
      <tr><td>Largest disk moves</td><td>1</td><td>2</td></tr>
      <tr><td>Times disks 1–9 are moved as a tower</td><td>2</td><td>3</td></tr>
      <tr><td>Total moves</td><td>1,023</td><td>1,535</td></tr>
      <tr><td>Points awarded</td><td>${points[0]}</td><td>${points[1]}</td></tr>
    </table>
    <p>Direct: 511 + 1 + 511 = 1,023 &nbsp;·&nbsp; Indirect: 511 + 1 + 511 + 1 + 511 = 1,535</p>
    <p>The indirect approach takes 512 extra moves.</p>
  `, 10000)

  await context.close()
  await page.video().saveAs(VIDEO)
})
