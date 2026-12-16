import { keepPreviousData, useInfiniteQuery } from '@tanstack/react-query'
import { fetchRecipeSuggestions, type Ingredient } from './api.ts'

export const RECIPES_PER_PAGE = 20

export function useRecipeSuggestions(ingredients: Ingredient[], pantry: boolean) {
  const ingredientIds = ingredients.map((ingredient) => ingredient.id).sort((left, right) => left - right)
  return useInfiniteQuery({
    queryKey: ['recipes', ingredientIds, pantry],
    queryFn: ({ pageParam, signal }) => fetchRecipeSuggestions({ ingredientIds, pantry, page: pageParam }, signal),
    initialPageParam: 1,
    getNextPageParam: (lastPage) => (lastPage.page * RECIPES_PER_PAGE < lastPage.total ? lastPage.page + 1 : undefined),
    enabled: ingredientIds.length > 0,
    placeholderData: keepPreviousData,
  })
}
