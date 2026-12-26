import { useState, useRef, useEffect } from 'react'
import { ArrowLeftIcon } from './icons'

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
  })
  const [saving, setSaving] = useState(false)
  const [saveError, setSaveError] = useState(null)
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

  const inputClass =
    'w-full bg-zinc-950 border border-zinc-800 rounded-lg px-4 py-3 text-sm text-white placeholder-zinc-600 outline-none focus:border-blue-500 focus:ring-1 focus:ring-blue-500 transition-colors'

  const labelClass =
    'block text-xs font-medium text-zinc-500 uppercase tracking-wider mb-1.5'

  return (
    <div className="flex flex-col flex-1 min-h-0">
      {/* Header: back button + title */}
      <div className="flex items-center gap-3 py-5 border-b border-zinc-800/60">
        <button
          type="button"
          onClick={onBack}
          className="w-11 h-11 flex items-center justify-center rounded-lg text-zinc-400 hover:text-white hover:bg-zinc-800/60 transition-colors cursor-pointer shrink-0"
          aria-label="Back"
        >
          <ArrowLeftIcon className="w-5 h-5" />
        </button>
        <div className="flex-1 min-w-0">
          <h1 className="text-xl font-bold tracking-tight text-white truncate">
            {isEditMode ? 'Edit Note' : 'Add Note'}
          </h1>
          <p className="text-sm text-zinc-500 truncate">{deck.name}</p>
        </div>
      </div>

      {/* Form */}
      <div className="flex-1 scroll-overlay py-6">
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
              Options <span className="text-zinc-600 normal-case">(click the number to mark correct)</span>
            </label>
            <div className="flex flex-col gap-3">
              {[1, 2, 3, 4].map((n) => (
                <div
                  key={n}
                  className={`flex items-center gap-2 bg-zinc-950 rounded-lg px-3 py-2 transition-colors focus-within:border-blue-500 focus-within:ring-1 focus-within:ring-blue-500 ${
                    form.answer === n
                      ? 'border-2 border-blue-500'
                      : 'border border-zinc-800'
                  }`}
                >
                  <button
                    type="button"
                    onClick={() => setForm((f) => ({ ...f, answer: n }))}
                    className={`w-7 h-7 flex items-center justify-center rounded-md text-xs font-bold transition-colors cursor-pointer shrink-0 ${
                      form.answer === n
                        ? 'bg-blue-600 text-white'
                        : 'bg-zinc-800 text-zinc-500 hover:bg-zinc-700 hover:text-white'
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
                    className="flex-1 bg-transparent text-sm text-white placeholder-zinc-600 outline-none border-none"
                  />
                </div>
              ))}
            </div>
          </div>

          {/* Explanation (optional) */}
          <div>
            <label className={labelClass}>
              Explanation <span className="text-zinc-600 normal-case">(optional)</span>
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
              Tags <span className="text-zinc-600 normal-case">(optional, comma-separated)</span>
            </label>
            <input
              type="text"
              value={form.tags}
              onChange={set('tags')}
              placeholder="e.g. math, algebra, basics"
              className={inputClass}
            />
          </div>

          {/* Save error */}
          {saveError && (
            <p className="text-sm text-red-400">{saveError}</p>
          )}

          {/* Buttons */}
          <div className="flex gap-3 justify-end pt-2 pb-8">
            <button
              type="button"
              onClick={onBack}
              className="px-6 py-3 rounded-lg text-sm font-medium text-zinc-400 hover:text-white hover:bg-zinc-800 transition-colors cursor-pointer"
            >
              Cancel
            </button>
            <button
              type="button"
              onClick={handleSave}
              disabled={!isValid || saving}
              className="px-6 py-3 rounded-lg text-sm font-medium bg-blue-600 text-white hover:bg-blue-500 active:bg-blue-700 transition-colors cursor-pointer disabled:opacity-40 disabled:cursor-not-allowed"
            >
              {saving ? 'Saving...' : isEditMode ? 'Save Changes' : 'Save Note'}
            </button>
          </div>
        </div>
      </div>
    </div>
  )
}
