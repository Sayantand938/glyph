import { useState } from 'react'
import { ArrowLeftIcon } from './icons'
import { MarkdownText } from './MarkdownText'
import { NoteImage } from './NoteImage'
import { OptionButton } from './study/OptionButton'
import { ExplanationBox } from './study/ExplanationBox'

/// Note preview page — study-mode dry run of a single card.
/// Full page navigated from Browse via the note kebab menu (replaces the
/// old modal). Shows the card exactly as it appears in a study session:
/// tags, question, option buttons, answer hidden. Clicking an option
/// reveals correct/wrong feedback + explanation. Pure local state —
/// does not affect FSRS scheduling. Mirrors Flutter note_preview_page.dart.
export function NotePreviewPage({ deck, note, onBack }) {
  const [selectedOption, setSelectedOption] = useState(null)
  const [answered, setAnswered] = useState(false)

  const options = [note.option1, note.option2, note.option3, note.option4]
  const tags = note.tags ? note.tags.split(',').map((t) => t.trim()).filter(Boolean) : []

  const handleOptionClick = (idx) => {
    if (answered) return
    setSelectedOption(idx)
    setAnswered(true)
  }

  return (
    <div className="flex flex-col flex-1 min-h-0">
      {/* Header — mirrors BrowsePage header */}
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
            Preview
          </h1>
          <p className="text-sm text-term-green truncate">{deck.name}</p>
        </div>
      </div>

      {/* Card body — same layout as the study card */}
      <div className="flex-1 scroll-overlay min-h-0 py-6">
        {tags.length > 0 && (
          <div className="flex flex-wrap gap-1.5 mb-3">
            {tags.map((tag) => (
              <span key={tag} className="badge text-term-dim text-xs">
                {tag}
              </span>
            ))}
          </div>
        )}
        <div className="text-lg font-medium text-term-green leading-relaxed mb-4">
          <MarkdownText>{note.question}</MarkdownText>
        </div>
        <NoteImage path={note.imagePath} className="mb-4" />
        <div className="flex flex-col gap-2">
          {options.map((option, i) => {
            const idx = i + 1
            return (
              <OptionButton
                key={idx}
                index={idx}
                option={option}
                isSelected={selectedOption === idx}
                isCorrect={note.answer === idx}
                showFeedback={answered}
                answered={answered}
                onClick={() => handleOptionClick(idx)}
              />
            )
          })}
        </div>
        {answered && <ExplanationBox explanation={note.explanation} />}
      </div>
    </div>
  )
}
