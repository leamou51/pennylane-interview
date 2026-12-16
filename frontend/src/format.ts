export function recipeCountLabel(total: number) {
  return `${total} ${total === 1 ? 'recipe' : 'recipes'}`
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
