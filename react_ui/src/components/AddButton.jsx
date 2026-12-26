import { PlusIcon } from './icons'

/// Blue filled add button — icon only.
export function AddButton({ onClick }) {
  return (
    <button
      type="button"
      onClick={onClick}
      className="shrink-0 w-11 h-11 flex items-center justify-center rounded-lg bg-blue-600 hover:bg-blue-500 active:bg-blue-700 transition-colors cursor-pointer"
      aria-label="Add"
    >
      <PlusIcon className="w-5 h-5 text-white" />
    </button>
  )
}
