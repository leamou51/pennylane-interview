import type { MissingCounts } from './api.ts'

export function recipeCountLabel(total: number) {
  return `${total} ${total === 1 ? 'recipe' : 'recipes'}`
}

export function almostReadyCount(counts: MissingCounts) {
  return counts['1'] + counts['2']
}

export function readySummary(counts: MissingCounts) {
  const ready = counts['0'] === 0 ? 'None ready to cook yet' : `${counts['0']} ready to cook`
  const almostReady = almostReadyCount(counts)
  return almostReady === 0 ? ready : `${ready} · ${almostReady} missing 1 or 2 ingredients`
}

export function readyTitle(counts: MissingCounts) {
  return counts['0'] === 0 ? 'No recipe ready to cook yet' : `${recipeCountLabel(counts['0'])} ready to cook`
}

export function formatDuration(minutes: number) {
  if (minutes < 60) return `${minutes} min`
  const hours = Math.floor(minutes / 60)
  const rest = minutes % 60
  return rest === 0 ? `${hours} h` : `${hours} h ${rest}`
}

export function formatRating(rating: number) {
  return rating.toFixed(2).replace(/0$/, '')
}

export function otherItemsLabel(count: number) {
  return `+${count} other ${count === 1 ? 'item' : 'items'}`
}

export function missingLabel(count: number) {
  return count === 0 ? 'Ready to cook' : `Missing ${count} ${count === 1 ? 'ingredient' : 'ingredients'}`
}
