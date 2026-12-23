import { TranslationsContext } from './translations'

export default function TranslationsProvider({ messages, children }) {
  return <TranslationsContext.Provider value={messages}>{children}</TranslationsContext.Provider>
}
