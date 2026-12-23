import { createContext, useCallback, useContext } from 'react'

export const TranslationsContext = createContext(null)

export function useTranslation() {
  const messages = useContext(TranslationsContext)
  const translate = useCallback((key, values = {}) => {
    const message = messages[key]
    if (typeof message !== 'string') throw new Error(`Missing game translation: ${key}`)
    return message.replace(/%\{(\w+)\}/g, (_match, name) => {
      if (!Object.hasOwn(values, name)) throw new Error(`Missing translation value: ${name}`)
      return String(values[name])
    })
  }, [messages])
  if (!messages) throw new Error('Game translations are missing')
  return translate
}
