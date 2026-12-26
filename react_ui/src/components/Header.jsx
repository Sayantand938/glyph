import { CubeIcon, GearIcon } from './icons'

/// Branding header — logo, app name, settings gear.
export function Header({ onSettingsClick }) {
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
        onClick={onSettingsClick}
        className="w-11 h-11 flex items-center justify-center rounded-lg text-zinc-400 hover:text-white hover:bg-zinc-800/60 transition-colors cursor-pointer"
        aria-label="Settings"
      >
        <GearIcon className="w-5 h-5" />
      </button>
    </header>
  )
}
