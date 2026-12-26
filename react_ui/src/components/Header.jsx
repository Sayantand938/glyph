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
    <header className="flex items-center justify-between py-5 border-b border-zinc-800/60">
      <div className="flex items-center gap-3">
        <div className="w-9 h-9 rounded-lg bg-white flex items-center justify-center">
          <CubeIcon className="w-5 h-5 text-black" />
        </div>
        <span className="text-xl font-bold tracking-tight text-white">
          Glyph
        </span>
      </div>

      <button
        type="button"
        onClick={handleSettingsClick}
        className="w-11 h-11 flex items-center justify-center rounded-lg text-zinc-400 hover:text-white hover:bg-zinc-800/60 transition-colors cursor-pointer"
        aria-label="Settings"
      >
        <GearIcon className="w-5 h-5" />
      </button>

      {showToast && (
        <div className="fixed bottom-6 left-1/2 -translate-x-1/2 px-4 py-2 rounded-lg bg-zinc-900 border border-zinc-800 text-zinc-400 text-sm shadow-lg">
          Settings coming soon
        </div>
      )}
    </header>
  )
}
