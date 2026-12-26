import { ZapIcon, ClockIcon, ListIcon, PlusIcon } from '../icons'

/// Action buttons: Study New, Study Due, Browse, Add Note.
export function ActionButtons({ onStudyNew, onStudyDue, onBrowse, onAddNote }) {
  return (
    <div className="flex flex-col gap-3">
      <div className="grid grid-cols-2 gap-3">
        <ActionButton
          label="Study New"
          variant="blue"
          icon={<ZapIcon className="w-4 h-4" />}
          onClick={onStudyNew}
        />
        <ActionButton
          label="Study Due"
          variant="green"
          icon={<ClockIcon className="w-4 h-4" />}
          onClick={onStudyDue}
        />
      </div>
      <div className="grid grid-cols-2 gap-3">
        <ActionButton
          label="Browse"
          variant="zinc"
          icon={<ListIcon className="w-4 h-4" />}
          onClick={onBrowse}
        />
        <ActionButton
          label="Add Note"
          variant="zinc"
          icon={<PlusIcon className="w-4 h-4" />}
          onClick={onAddNote}
        />
      </div>
    </div>
  )
}

function ActionButton({ label, variant, icon, onClick }) {
  const variants = {
    blue: 'bg-blue-600 hover:bg-blue-500 active:bg-blue-700 text-white',
    green: 'bg-emerald-600 hover:bg-emerald-500 active:bg-emerald-700 text-white',
    zinc: 'bg-zinc-800 hover:bg-zinc-700 active:bg-zinc-600 text-zinc-200',
  }

  return (
    <button
      type="button"
      onClick={onClick}
      className={`flex items-center justify-center gap-2 px-6 py-4 rounded-lg font-medium transition-colors cursor-pointer ${variants[variant]}`}
    >
      {icon}
      <span className="text-sm">{label}</span>
    </button>
  )
}
