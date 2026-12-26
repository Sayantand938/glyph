import { useState, useRef, useEffect } from 'react'
import { ArrowLeftIcon } from './icons'
import { NoteImage } from './NoteImage'
import { api } from '../api'

/// Add/Edit Note full page — MCQ form with question, 4 options, answer, explanation, tags.
/// Navigated to from DeckPreview (add mode) or StudyPage (edit mode via 'e' key, add mode via 'a' key).
/// When `note` prop is provided, pre-populates fields and updates via PUT.
/// Press Escape to cancel, Ctrl+Enter to save.
export function AddNotePage({ deck, note, onBack, onSave }) {
  const isEditMode = note != null
  const [form, setForm] = useState({
    question: note?.question ?? '',
    option1: note?.option1 ?? '',
    option2: note?.option2 ?? '',
    option3: note?.option3 ?? '',
    option4: note?.option4 ?? '',
    answer: note?.answer ?? 1,
    explanation: note?.explanation ?? '',
    tags: note?.tags ?? '',
    imagePath: note?.imagePath ?? null,
  })
  const [saving, setSaving] = useState(false)
  const [saveError, setSaveError] = useState(null)
  const [uploading, setUploading] = useState(false)
  const questionRef = useRef(null)

  useEffect(() => {
    setTimeout(() => questionRef.current?.focus(), 50)
  }, [])

  // Escape → cancel, Ctrl+Enter → save
  // Use a ref for handleSave to avoid re-registering the listener every render
  const handleSaveRef = useRef(null)
  useEffect(() => {
    const handler = (e) => {
      if (e.code === 'Escape') {
        e.preventDefault()
        onBack()
      } else if (e.code === 'Enter' && (e.ctrlKey || e.metaKey)) {
        e.preventDefault()
        handleSaveRef.current?.()
      }
    }
    document.addEventListener('keydown', handler)
    return () => document.removeEventListener('keydown', handler)
  }, [onBack])

  const set = (field) => (e) => {
    const value = field === 'answer' ? parseInt(e.target.value, 10) : e.target.value
    setForm((f) => ({ ...f, [field]: value }))
  }

  // Paste an image from the clipboard anywhere on the form — the bytes are
  // uploaded to the server (saved to data/media/) and only the returned
  // relative path is kept in form state / stored on the note.
  const handlePaste = async (e) => {
    const items = e.clipboardData?.items
    if (!items) return
    const imageItem = [...items].find((item) => item.type.startsWith('image/'))
    if (!imageItem) return // text paste — let it through
    e.preventDefault()
    const file = imageItem.getAsFile()
    if (!file) return
    const ext = (file.type.split('/')[1] || 'png').replace('jpeg', 'jpg')
    setUploading(true)
    setSaveError(null)
    try {
      const path = await api.uploadImage(file, ext)
      setForm((f) => ({ ...f, imagePath: path }))
    } catch (err) {
      console.error('Failed to upload image:', err)
      setSaveError('Failed to upload image. Is the server running?')
    } finally {
      setUploading(false)
    }
  }

  const isValid =
    form.question.trim() &&
    form.option1.trim() &&
    form.option2.trim() &&
    form.option3.trim() &&
    form.option4.trim() &&
    form.answer >= 1 &&
    form.answer <= 4

  const handleSave = async () => {
    if (!isValid || saving) return
    setSaving(true)
    setSaveError(null)
    try {
      await onSave(deck.id, {
        question: form.question.trim(),
        option1: form.option1.trim(),
        option2: form.option2.trim(),
        option3: form.option3.trim(),
        option4: form.option4.trim(),
        answer: form.answer,
        explanation: form.explanation.trim() || null,
        tags: form.tags.trim() || null,
        imagePath: form.imagePath,
      }, note?.id) // Pass note ID for edit mode
      onBack() // Return after save
    } catch (e) {
      console.error('Failed to save note:', e)
      setSaveError('Failed to save note. Is the server running?')
    } finally {
      setSaving(false)
    }
  }
  handleSaveRef.current = handleSave

  const inputClass = 'input px-4 py-3 text-sm'

  const labelClass =
    'block text-xs font-medium text-term-green uppercase tracking-wider mb-1.5'

  return (
    <div className="flex flex-col flex-1 min-h-0">
      {/* Header: back button + title */}
      <div className="flex items-center gap-3 py-5 border-b border-term-faint">
        <button
          type="button"
          onClick={onBack}
          className="icon-btn"
          aria-label="Back"
        >
          <ArrowLeftIcon className="w-5 h-5" />
        </button>
        <div className="flex-1 min-w-0">
          <h1 className="text-xl font-bold tracking-tight text-term-green truncate">
            {isEditMode ? 'Edit Note' : 'Add Note'}
          </h1>
          <p className="text-sm text-term-green truncate">{deck.name}</p>
        </div>
      </div>

      {/* Form */}
      <div className="flex-1 scroll-overlay py-6" onPaste={handlePaste}>
        <div className="flex flex-col gap-5 max-w-2xl px-1">
          {/* Question */}
          <div>
            <label className={labelClass}>Question</label>
            <textarea
              ref={questionRef}
              value={form.question}
              onChange={set('question')}
              placeholder="Enter the question..."
              rows={3}
              className={`${inputClass} resize-none`}
            />
          </div>

          {/* Options — full width, click number badge to mark correct answer */}
          <div>
            <label className={labelClass}>
              Options <span className="text-term-dim normal-case">(click the number to mark correct)</span>
            </label>
            <div className="flex flex-col gap-3">
              {[1, 2, 3, 4].map((n) => (
                <div
                  key={n}
                  className={`flex items-center gap-2 bg-term-surface rounded-lg px-3 py-2 transition-colors focus-within:border-term-green focus-within:ring-1 focus-within:ring-term-green ${
                    form.answer === n
                      ? 'border-2 border-term-green'
                      : 'border border-term-faint glow'
                  }`}
                >
                  <button
                    type="button"
                    onClick={() => setForm((f) => ({ ...f, answer: n }))}
                    className={`w-7 h-7 flex items-center justify-center rounded-md text-xs font-bold transition-colors cursor-pointer shrink-0 ${
                      form.answer === n
                        ? 'bg-term-green/10 border border-term-green text-term-green'
                        : 'bg-term-surface text-term-green hover:bg-term-green/10'
                    }`}
                    aria-label={`Mark option ${n} as correct`}
                  >
                    {n}
                  </button>
                  <input
                    type="text"
                    value={form[`option${n}`]}
                    onChange={set(`option${n}`)}
                    placeholder={`Option ${n}...`}
                    className="flex-1 bg-transparent text-sm text-term-green outline-none border-none"
                  />
                </div>
              ))}
            </div>
          </div>

          {/* Explanation (optional) */}
          <div>
            <label className={labelClass}>
              Explanation <span className="text-term-dim normal-case">(optional)</span>
            </label>
            <textarea
              value={form.explanation}
              onChange={set('explanation')}
              placeholder="Why is this the correct answer?"
              rows={3}
              className={`${inputClass} resize-none`}
            />
          </div>

          {/* Tags (optional) */}
          <div>
            <label className={labelClass}>
              Tags <span className="text-term-dim normal-case">(optional, comma-separated)</span>
            </label>
            <input
              type="text"
              value={form.tags}
              onChange={set('tags')}
              placeholder="e.g. math, algebra, basics"
              className={inputClass}
            />
          </div>

          {/* Image (optional) — paste from clipboard */}
          <div>
            <label className={labelClass}>
              Image <span className="text-term-dim normal-case">(optional, paste with Ctrl+V)</span>
            </label>
            {form.imagePath ? (
              <div className="flex items-start gap-3">
                <NoteImage path={form.imagePath} className="max-h-40" />
                <button
                  type="button"
                  onClick={() => setForm((f) => ({ ...f, imagePath: null }))}
                  className="btn px-4 py-2 text-xs shrink-0"
                >
                  Remove
                </button>
              </div>
            ) : (
              <p className="text-xs text-term-dim">
                {uploading
                  ? 'Uploading...'
                  : 'No image — copy an image, then press Ctrl+V anywhere on this page.'}
              </p>
            )}
          </div>

          {/* Save error */}
          {saveError && (
            <p className="text-sm text-term-red">{saveError}</p>
          )}

          {/* Buttons */}
          <div className="flex gap-3 justify-end pt-2 pb-8">
            <button
              type="button"
              onClick={onBack}
              className="btn px-6 py-3 text-sm"
            >
              Cancel
            </button>
            <button
              type="button"
              onClick={handleSave}
              disabled={!isValid || saving}
              className="btn px-6 py-3 text-sm disabled:opacity-40 disabled:cursor-not-allowed"
            >
              {saving ? 'Saving...' : isEditMode ? 'Save Changes' : 'Save Note'}
            </button>
          </div>
        </div>
      </div>
    </div>
  )
}
