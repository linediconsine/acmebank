import { flushSync } from 'react-dom'

// Animates a React update with a view transition, where supported and wanted.
export async function withViewTransition(update) {
  const reducedMotion = window.matchMedia('(prefers-reduced-motion: reduce)').matches
  if (!document.startViewTransition || reducedMotion) return update()

  await document.startViewTransition(() => flushSync(update)).updateCallbackDone
}
