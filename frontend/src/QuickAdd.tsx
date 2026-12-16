import { Button, Group, Stack, Text } from '@mantine/core'
import { useQueries } from '@tanstack/react-query'
import { type Ingredient, searchIngredients } from './api.ts'
import { QUICK_ADD_NAMES } from './quickAdd.ts'

type QuickAddProps = {
  ingredients: Ingredient[]
  onAdd: (ingredient: Ingredient) => void
}

function PlusIcon() {
  return (
    <svg width={14} height={14} viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth={2} strokeLinecap="round" aria-hidden>
      <path d="M12 5v14M5 12h14" />
    </svg>
  )
}

export function QuickAdd({ ingredients, onAdd }: QuickAddProps) {
  const searches = useQueries({
    queries: QUICK_ADD_NAMES.map((name) => ({
      queryKey: ['ingredients', name],
      queryFn: ({ signal }: { signal: AbortSignal }) => searchIngredients(name, signal),
    })),
  })

  if (searches.some((search) => search.isPending)) return null

  const offered = QUICK_ADD_NAMES.flatMap((name, index) => {
    const match = searches[index].data?.find((result) => result.name === name)
    if (!match || ingredients.some((existing) => existing.id === match.id)) return []
    return [{ id: match.id, name: match.name }]
  })

  if (offered.length === 0) return null

  return (
    <Stack gap="xs">
      <Text size="sm" fw={500}>
        {ingredients.length === 0 ? 'Not sure where to start? Pick a few' : 'Quick add'}
      </Text>
      <Group gap="xs">
        {offered.map((ingredient) => (
          <Button
            key={ingredient.id}
            variant="default"
            radius="xl"
            size="compact-sm"
            h={30}
            px="sm"
            fw={400}
            leftSection={<PlusIcon />}
            onClick={() => onAdd(ingredient)}
          >
            {ingredient.name}
          </Button>
        ))}
      </Group>
    </Stack>
  )
}
