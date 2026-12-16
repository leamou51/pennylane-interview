import { QueryClient } from '@tanstack/react-query'

export function createQueryClient({ retry = 1 }: { retry?: number | boolean } = {}) {
  return new QueryClient({
    defaultOptions: {
      queries: {
        retry,
        staleTime: Infinity,
        refetchOnWindowFocus: false,
      },
    },
  })
}
