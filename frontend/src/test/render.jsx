import { render as testingLibraryRender } from '@testing-library/react'
import TranslationsProvider from '../TranslationsProvider'
import englishMessages from '../locales/en.json'
import spanishMessages from '../locales/es.json'

export const english = englishMessages
export const spanish = spanishMessages

export function render(ui, { messages = english, ...options } = {}) {
  return testingLibraryRender(ui, {
    wrapper: ({ children }) => <TranslationsProvider messages={messages}>{children}</TranslationsProvider>,
    ...options,
  })
}
