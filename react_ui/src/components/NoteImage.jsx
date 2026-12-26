import { api } from '../api'

/// Note image — renders the image stored at note.imagePath.
/// The path is relative ('media/<file>'); the dart_server serves the
/// bytes from data/media/ at /media/<file>. Flutter reads the same
/// files directly from disk. Mirrors Flutter's NoteImage widget.
export function NoteImage({ path, className = '' }) {
  if (!path) return null
  return (
    <img
      src={api.mediaUrl(path)}
      alt="Note attachment"
      className={`max-h-64 rounded-md border border-term-faint bg-black object-contain ${className}`}
    />
  )
}
