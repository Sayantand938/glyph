import { useState, useEffect, useRef } from 'react'

/// Base Dialog — reusable modal with overlay, panel, title, content, and actions.
/// Closes on overlay click and Escape key.
export function Dialog({ open, onClose, title, children, actions }) {
  useEffect(() => {
    if (!open) return
    const handleKeyDown = (e) => {
      if (e.key === 'Escape') onClose()
    }
    document.addEventListener('keydown', handleKeyDown)
    return () => document.removeEventListener('keydown', handleKeyDown)
  }, [open, onClose])

  if (!open) return null

  return (
    <div
      className="fixed inset-0 z-50 flex items-center justify-center bg-black/60 backdrop-blur-sm"
      onClick={onClose}
    >
      <div
        className="dialog-panel max-w-sm w-full mx-4 p-6"
        onClick={(e) => e.stopPropagation()}
      >
        {title && (
          <h2 className="text-lg font-bold text-term-green mb-2">{title}</h2>
        )}
        <div className="text-sm text-term-green">{children}</div>
        {actions && (
          <div className="flex justify-end gap-3 mt-4">{actions}</div>
        )}
      </div>
    </div>
  )
}

/// ConfirmDialog — Yes/No confirmation modal.
export function ConfirmDialog({ open, onClose, onConfirm, title, message, confirmLabel = 'Delete', cancelLabel = 'Cancel', danger = true }) {
  const handleConfirm = () => {
    onConfirm()
    onClose()
  }

  return (
    <Dialog
      open={open}
      onClose={onClose}
      title={title}
      actions={
        <>
          <button
            type="button"
            onClick={onClose}
            className="btn px-6 py-3 text-sm"
          >
            {cancelLabel}
          </button>
          <button
            type="button"
            onClick={handleConfirm}
            className="btn px-6 py-3 text-sm"
          >
            {confirmLabel}
          </button>
        </>
      }
    >
      {message}
    </Dialog>
  )
}

/// PromptDialog — text input modal with initial value support.
export function PromptDialog({ open, onClose, onSubmit, title, initialValue = '', placeholder = '', submitLabel = 'Save', cancelLabel = 'Cancel' }) {
  const [value, setValue] = useState(initialValue)
  const inputRef = useRef(null)

  useEffect(() => {
    if (open) {
      setValue(initialValue)
      setTimeout(() => inputRef.current?.focus(), 50)
    }
  }, [open, initialValue])

  const handleSubmit = () => {
    const trimmed = value.trim()
    if (!trimmed) return
    onSubmit(trimmed)
    onClose()
  }

  return (
    <Dialog
      open={open}
      onClose={onClose}
      title={title}
      actions={
        <>
          <button
            type="button"
            onClick={onClose}
            className="btn px-6 py-3 text-sm"
          >
            {cancelLabel}
          </button>
          <button
            type="button"
            onClick={handleSubmit}
            disabled={!value.trim()}
            className="btn px-6 py-3 text-sm disabled:opacity-40 disabled:cursor-not-allowed"
          >
            {submitLabel}
          </button>
        </>
      }
    >
      <input
        ref={inputRef}
        type="text"
        value={value}
        onChange={(e) => setValue(e.target.value)}
        placeholder={placeholder}
        onKeyDown={(e) => {
          if (e.key === 'Enter') handleSubmit()
        }}
        className="input px-4 py-3 text-sm"
      />
    </Dialog>
  )
}
