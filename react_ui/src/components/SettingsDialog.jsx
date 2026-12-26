import { Dialog } from './Dialog'

const THEMES = [
  { id: 'default', label: 'Default', desc: 'Borderless elevated cards' },
  { id: 'liquid-glass', label: 'Liquid Glass', desc: 'Transparent refractive glass' },
  { id: 'neo-brutalism', label: 'Neo Brutalism', desc: 'Thick borders, hard shadows' },
  { id: 'terminal', label: 'Terminal', desc: 'Retro green phosphor CRT' },
]

/// Settings dialog — theme selector with radio-style options.
export function SettingsDialog({ open, onClose, theme, onThemeChange }) {
  return (
    <Dialog open={open} onClose={onClose} title="Settings">
      <div className="flex flex-col gap-3">
        <p className="text-xs text-zinc-500 font-medium uppercase tracking-wider">Theme</p>
        {THEMES.map((t) => (
          <button
            key={t.id}
            type="button"
            onClick={() => onThemeChange(t.id)}
            className={`flex items-center gap-3 px-4 py-3 rounded-lg text-left transition-colors cursor-pointer ${
              theme === t.id
                ? 'bg-blue-950/50 text-white'
                : 'bg-zinc-800/50 text-zinc-400 hover:bg-zinc-800 hover:text-white'
            }`}
          >
            <span className={`w-4 h-4 rounded-full border-2 flex items-center justify-center shrink-0 ${
              theme === t.id ? 'border-blue-500' : 'border-zinc-600'
            }`}>
              {theme === t.id && <span className="w-2 h-2 rounded-full bg-blue-500" />}
            </span>
            <span>
              <span className="block text-sm font-medium">{t.label}</span>
              <span className="block text-xs text-zinc-500">{t.desc}</span>
            </span>
          </button>
        ))}
      </div>
    </Dialog>
  )
}
