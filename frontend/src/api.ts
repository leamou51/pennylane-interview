export type Ingredient = {
  id: number
  name: string
}

export async function searchIngredients(query: string, signal?: AbortSignal): Promise<Ingredient[]> {
  const response = await fetch(`/api/ingredients?q=${encodeURIComponent(query)}`, { signal })
  if (!response.ok) throw new Error(`Ingredient search failed with status ${response.status}`)
  return response.json()
}
