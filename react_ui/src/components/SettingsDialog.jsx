import { Dialog } from './Dialog'

/// Settings dialog — shows app info. Terminal is the only theme.
export function SettingsDialog({ open, onClose }) {
  return (
    <Dialog open={open} onClose={onClose} title="Settings">
      <div className="flex flex-col gap-3">
        <p className="text-xs text-term-green font-medium uppercase tracking-wider">Theme</p>
        <div className="px-4 py-3 rounded-lg bg-term-surface">
          <span className="block text-sm font-medium text-term-green">Terminal</span>
          <span className="block text-xs text-term-green">Retro green phosphor CRT</span>
        </div>
      </div>
    </Dialog>
  )
}
