import { createInstance } from 'i18next'
import { useCallback } from 'react'
import { initReactI18next, useTranslation as useI18nextTranslation } from 'react-i18next'
import english from './locales/en.json'
import spanish from './locales/es.json'

export const supportedLocales = Object.freeze(['en', 'es'])

export function createI18n(locale = 'en', messages) {
  const instance = createInstance()
  const language = supportedLocales.includes(locale) ? locale : 'en'

  instance.use(initReactI18next).init({
    lng: language,
    fallbackLng: 'en',
    resources: {
      en: { translation: messages || english },
      es: { translation: messages || spanish },
    },
    missingInterpolationHandler: (_message, [_placeholder, name]) => {
      throw new Error(`Missing translation value: ${name}`)
    },
    interpolation: {
      escapeValue: false,
      prefix: '%{',
      suffix: '}',
    },
  })

  return instance
}

export function useTranslation() {
  const { i18n, t } = useI18nextTranslation()
  return useCallback((key, values) => {
    if (!i18n.exists(key)) throw new Error(`Missing game translation: ${key}`)
    return t(key, values)
  }, [i18n, t])
}
