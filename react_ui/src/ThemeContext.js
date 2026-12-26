import { createContext, useContext } from 'react'

/// Theme mode: 'default' (borderless elevated) or 'liquid-glass'.
export const ThemeContext = createContext('default')

export function useTheme() {
  return useContext(ThemeContext)
}
