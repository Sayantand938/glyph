import { useEffect, useState } from 'react'
import { CubeIcon, GearIcon } from './icons'

/// Branding header — logo, app name, settings gear.
/// Settings gear shows a placeholder toast until the Settings page is built.
export function Header({ onSettingsClick }) {
  const [showToast, setShowToast] = useState(false)

  useEffect(() => {
    if (!showToast) return
    const timer = setTimeout(() => setShowToast(false), 3000)
    return () => clearTimeout(timer)
  }, [showToast])

  const handleSettingsClick = () => {
    onSettingsClick?.()
    setShowToast(true)
  }

  return (
    <header className="flex items-center justify-between py-5 border-b border-term-faint">
      <div className="flex items-center gap-3">
        <div className="w-9 h-9 rounded-lg bg-white flex items-center justify-center">
          <CubeIcon className="w-5 h-5 text-black" />
        </div>
        <span className="text-xl font-bold tracking-tight text-term-green">
          Glyph
        </span>
      </div>

      <button
        type="button"
        onClick={handleSettingsClick}
        className="icon-btn"
        aria-label="Settings"
      >
        <GearIcon className="w-5 h-5" />
      </button>

      {showToast && (
        <div className="fixed bottom-6 left-1/2 -translate-x-1/2 px-4 py-2 card text-term-green text-sm">
          Settings coming soon
        </div>
      )}
    </header>
  )
}
