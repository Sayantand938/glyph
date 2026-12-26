import { CubeIcon, GearIcon } from './icons'

/// Branding header — logo, app name, settings gear.
export function Header({ onSettingsClick }) {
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
        onClick={onSettingsClick}
        className="icon-btn"
        aria-label="Settings"
      >
        <GearIcon className="w-5 h-5" />
      </button>
    </header>
  )
}
