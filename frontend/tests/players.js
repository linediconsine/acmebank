import { randomUUID } from 'node:crypto'

// Unique credentials for one test account. Keep `prefix` short: nicknames are
// limited to 20 characters.
export function newPlayer(prefix) {
  const id = randomUUID()
  return {
    email: `${prefix}-${id}@example.test`,
    password: 'a secure test password',
    nickname: `${prefix}-${id.slice(0, 8)}`,
  }
}
