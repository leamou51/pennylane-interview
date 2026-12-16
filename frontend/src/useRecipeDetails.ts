import { useQuery } from '@tanstack/react-query'
import { fetchRecipeDetails, type Ingredient } from './api.ts'

export function useRecipeDetails(id: number | null, ingredients: Ingredient[], pantry: boolean) {
  const ingredientIds = ingredients.map((ingredient) => ingredient.id).sort((left, right) => left - right)
  return useQuery({
    queryKey: ['recipe', id, ingredientIds, pantry],
    queryFn: ({ signal }) => fetchRecipeDetails({ id: id as number, ingredientIds, pantry }, signal),
    enabled: id !== null,
  })
}
