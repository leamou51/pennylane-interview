import { useDebouncedValue } from '@mantine/hooks'
import { keepPreviousData, useQuery } from '@tanstack/react-query'
import { searchIngredients } from './api.ts'

export const SEARCH_DEBOUNCE_MS = 200

export function useIngredientSearch(input: string) {
  const query = input.trim()
  const [debouncedQuery] = useDebouncedValue(query, SEARCH_DEBOUNCE_MS)
  const search = useQuery({
    queryKey: ['ingredients', debouncedQuery],
    queryFn: ({ signal }) => searchIngredients(debouncedQuery, signal),
    enabled: debouncedQuery !== '',
    placeholderData: keepPreviousData,
  })

  const settled = query !== '' && debouncedQuery === query && !search.isFetching && !search.isPlaceholderData
  return {
    query,
    results: query === '' ? [] : (search.data ?? []),
    noMatch: settled && search.isSuccess && search.data.length === 0,
    failed: settled && search.isError,
  }
}
