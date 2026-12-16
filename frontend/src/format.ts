export function recipeCountLabel(total: number) {
  return `${total} ${total === 1 ? 'recipe' : 'recipes'}`
}
