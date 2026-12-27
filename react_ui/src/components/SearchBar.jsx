import { SearchIcon } from './icons'

/// Search input with leading icon.
export function SearchBar({ value, onChange, placeholder = 'Search...' }) {
  return (
    <div className="flex-1 relative">
      <SearchIcon className="absolute left-3 top-1/2 -translate-y-1/2 w-5 h-5 text-term-green" />
      <input
        type="text"
        value={value}
        onChange={(e) => onChange(e.target.value)}
        placeholder={placeholder}
        className="input h-12 pl-10 pr-4 py-3 text-sm"
      />
    </div>
  )
}
