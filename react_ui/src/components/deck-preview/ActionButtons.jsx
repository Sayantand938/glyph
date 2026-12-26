import { ZapIcon, ClockIcon, ListIcon, PlusIcon } from '../icons'

/// Action buttons: Study New, Study Due, Browse, Add Note.
/// All variants render identically in the terminal theme (the old
/// blue/emerald/zinc variant classes were overridden by the generic
/// button rule) — so they all use .btn now.
export function ActionButtons({ onStudyNew, onStudyDue, onBrowse, onAddNote }) {
  return (
    <div className="flex flex-col gap-3">
      <div className="grid grid-cols-2 gap-3">
        <ActionButton
          label="Study New"
          icon={<ZapIcon className="w-4 h-4" />}
          onClick={onStudyNew}
        />
        <ActionButton
          label="Study Due"
          icon={<ClockIcon className="w-4 h-4" />}
          onClick={onStudyDue}
        />
      </div>
      <div className="grid grid-cols-2 gap-3">
        <ActionButton
          label="Browse"
          icon={<ListIcon className="w-4 h-4" />}
          onClick={onBrowse}
        />
        <ActionButton
          label="Add Note"
          icon={<PlusIcon className="w-4 h-4" />}
          onClick={onAddNote}
        />
      </div>
    </div>
  )
}

function ActionButton({ label, icon, onClick }) {
  return (
    <button
      type="button"
      onClick={onClick}
      className="btn flex items-center justify-center gap-2 px-6 py-4"
    >
      {icon}
      <span className="text-sm">{label}</span>
    </button>
  )
}
