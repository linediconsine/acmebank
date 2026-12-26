import { renderHook } from '@testing-library/react'
import { expect, test } from 'vitest'
import english from './locales/en.json'
import spanish from './locales/es.json'
import TranslationsProvider from './TranslationsProvider'
import { createI18n, useTranslation } from './translations'

function translation({ locale = 'en', messages } = {}) {
  const wrapper = ({ children }) => (
    <TranslationsProvider locale={locale} messages={messages}>
      {children}
    </TranslationsProvider>
  )

  return renderHook(() => useTranslation(), { wrapper }).result.current
}

test('replaces translation placeholders and keeps surrounding text', () => {
  const t = translation({
    messages: { summary: '%{player} scored %{points} points for %{player}' },
  })

  expect(t('summary', { player: 'Alex', points: 12 }))
    .toBe('Alex scored 12 points for Alex')
})

test('uses the locale provided by the backend bootstrap', () => {
  const t = translation({ locale: 'es' })

  expect(t('page_of', { page: 2, total: 10 })).toBe('Página 2 de 10')
})

test('falls back to English for an unsupported locale', () => {
  const i18n = createI18n('pt')

  expect(i18n.t('page_of', { page: 2, total: 10 })).toBe('Page 2 of 10')
})

test('reports a missing translation key', () => {
  const t = translation()

  expect(() => t('unknown_key')).toThrow('Missing game translation: unknown_key')
})

test('reports a missing interpolation value', () => {
  const t = translation()

  expect(() => t('page_of', { page: 1 })).toThrow('Missing translation value: total')
})

test('English and Spanish frontend catalogs stay aligned', () => {
  expect(Object.keys(spanish).sort()).toEqual(Object.keys(english).sort())

  for (const [key, value] of Object.entries(english)) {
    const placeholderPattern = /%\{[^}]+\}/g
    expect(spanish[key].match(placeholderPattern)?.sort())
      .toEqual(value.match(placeholderPattern)?.sort())
  }
})
