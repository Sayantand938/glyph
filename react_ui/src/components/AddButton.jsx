import { PlusIcon } from './icons'

/// Filled add button — icon only. Renders as a bordered icon button
/// (the old bg-blue-600 variant was overridden by the generic button rule).
export function AddButton({ onClick }) {
  return (
    <button
      type="button"
      onClick={onClick}
      className="icon-btn"
      aria-label="Add"
    >
      <PlusIcon className="w-5 h-5" />
    </button>
  )
}
