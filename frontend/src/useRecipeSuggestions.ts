import { keepPreviousData, useQuery } from '@tanstack/react-query'
import { fetchRecipeSuggestions, type Ingredient } from './api.ts'

export function useRecipeSuggestions(ingredients: Ingredient[], pantry: boolean) {
  const ingredientIds = ingredients.map((ingredient) => ingredient.id).sort((left, right) => left - right)
  return useQuery({
    queryKey: ['recipes', ingredientIds, pantry, 1],
    queryFn: ({ signal }) => fetchRecipeSuggestions({ ingredientIds, pantry, page: 1 }, signal),
    enabled: ingredientIds.length > 0,
    placeholderData: keepPreviousData,
  })
}
