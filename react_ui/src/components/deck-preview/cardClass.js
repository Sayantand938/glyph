/// Returns the card class for the active theme.
/// Liquid glass uses the CSS class; default uses Tailwind elevated style.
/// Neo-brutalism uses thick borders + hard shadows.
export function cardClass(theme, variant = '') {
  if (theme === 'liquid-glass') return `liquid-glass ${variant}`
  if (theme === 'neo-brutalism') {
    const nbVariants = {
      'liquid-glass-blue': 'nb-card-cyan',
      'liquid-glass-amber': 'nb-card-yellow',
      'liquid-glass-emerald': 'nb-card-lime',
      '': '',
    }
    return `nb-card ${nbVariants[variant] || ''}`.trim()
  }
  return 'rounded-lg bg-zinc-900 shadow-lg shadow-black/50'
}
