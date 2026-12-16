export type Ingredient = {
  id: number
  name: string
}

export type IngredientMatch = Ingredient & {
  matched_alias: string | null
}

export async function searchIngredients(query: string, signal?: AbortSignal): Promise<IngredientMatch[]> {
  const response = await fetch(`/api/ingredients?q=${encodeURIComponent(query)}`, { signal })
  if (!response.ok) throw new Error(`Ingredient search failed with status ${response.status}`)
  return response.json()
}

export type MissingCounts = Record<'0' | '1' | '2', number>

export type RecipeCard = {
  id: number
  title: string
  image_url: string | null
  rating: number
  total_time: number | null
  raw_category: string | null
  missing_count: number
  missing: string[]
  other_count: number
}

export type RecipeSuggestions = {
  recipes: RecipeCard[]
  counts: MissingCounts
  total: number
  page: number
}

export async function fetchRecipeSuggestions(
  { ingredientIds, pantry, page }: { ingredientIds: number[]; pantry: boolean; page: number },
  signal?: AbortSignal,
): Promise<RecipeSuggestions> {
  const params = new URLSearchParams()
  for (const id of ingredientIds) params.append('ingredient_ids[]', String(id))
  params.set('pantry', String(pantry))
  params.set('page', String(page))
  const response = await fetch(`/api/recipes?${params}`, { signal })
  if (!response.ok) throw new Error(`Recipe suggestions failed with status ${response.status}`)
  return response.json()
}

export type LineStatus = 'have' | 'missing' | 'pantry' | 'other'

export type RecipeDetails = {
  id: number
  title: string
  image_url: string | null
  rating: number
  raw_category: string | null
  author: string | null
  prep_time: number | null
  cook_time: number | null
  total_time: number | null
  ingredients: { text: string; status: LineStatus }[]
  have_count: number
  known_count: number
}

export async function fetchRecipeDetails(
  { id, ingredientIds, pantry }: { id: number; ingredientIds: number[]; pantry: boolean },
  signal?: AbortSignal,
): Promise<RecipeDetails> {
  const params = new URLSearchParams()
  for (const ingredientId of ingredientIds) params.append('ingredient_ids[]', String(ingredientId))
  params.set('pantry', String(pantry))
  const response = await fetch(`/api/recipes/${id}?${params}`, { signal })
  if (!response.ok) throw new Error(`Recipe details failed with status ${response.status}`)
  return response.json()
}
