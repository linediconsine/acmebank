import { useMemo } from 'react'
import { I18nextProvider } from 'react-i18next'
import { createI18n } from './translations'

export default function TranslationsProvider({ locale = 'en', messages, children }) {
  const i18n = useMemo(() => createI18n(locale, messages), [locale, messages])
  return <I18nextProvider i18n={i18n}>{children}</I18nextProvider>
}
