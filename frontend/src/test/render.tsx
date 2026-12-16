import { MantineProvider } from '@mantine/core'
import { QueryClientProvider } from '@tanstack/react-query'
import { render } from '@testing-library/react'
import type { ReactElement } from 'react'
import { createQueryClient } from '../queryClient.ts'

export function renderWithProviders(ui: ReactElement) {
  return render(
    <MantineProvider env="test">
      <QueryClientProvider client={createQueryClient({ retry: false })}>{ui}</QueryClientProvider>
    </MantineProvider>,
  )
}
