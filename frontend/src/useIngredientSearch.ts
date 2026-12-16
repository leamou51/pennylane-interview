import { useDebouncedValue } from '@mantine/hooks'
import { useEffect, useState } from 'react'
import { type Ingredient, searchIngredients } from './api.ts'

export const SEARCH_DEBOUNCE_MS = 200

type SearchState = {
  query: string
  results: Ingredient[]
  failed: boolean
}

export function useIngredientSearch(input: string) {
  const query = input.trim()
  const [debouncedQuery] = useDebouncedValue(query, SEARCH_DEBOUNCE_MS)
  const [search, setSearch] = useState<SearchState>({ query: '', results: [], failed: false })

  useEffect(() => {
    if (debouncedQuery === '') return
    const controller = new AbortController()
    searchIngredients(debouncedQuery, controller.signal)
      .then((results) => setSearch({ query: debouncedQuery, results, failed: false }))
      .catch((error: unknown) => {
        if (controller.signal.aborted) return
        console.error(error)
        setSearch({ query: debouncedQuery, results: [], failed: true })
      })
    return () => controller.abort()
  }, [debouncedQuery])

  const settled = query !== '' && search.query === query
  return {
    query,
    results: query === '' ? [] : search.results,
    noMatch: settled && !search.failed && search.results.length === 0,
    failed: settled && search.failed,
  }
}
