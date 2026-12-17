import { Button, Stack, Text } from '@mantine/core'
import type { Ingredient } from './api.ts'
import { readySummary } from './format.ts'
import { useRecipeSuggestions } from './useRecipeSuggestions.ts'

type ShowRecipesButtonProps = {
  ingredients: Ingredient[]
  pantry: boolean
  onClick: () => void
}

export function ShowRecipesButton({ ingredients, pantry, onClick }: ShowRecipesButtonProps) {
  const suggestions = useRecipeSuggestions(ingredients, pantry)

  if (ingredients.length === 0) {
    return (
      <Stack gap={8}>
        <Button size="md" fullWidth disabled aria-describedby="show-recipes-hint">
          Show recipes
        </Button>
        <Text id="show-recipes-hint" size="sm" c="dimmed" ta="center">
          Add at least one ingredient to see recipes.
        </Text>
      </Stack>
    )
  }

  const firstPage = suggestions.isPlaceholderData ? undefined : suggestions.data?.pages[0]
  if (firstPage?.total === 0) {
    return (
      <Stack gap={8}>
        <Button size="md" fullWidth disabled aria-describedby="show-recipes-hint">
          No recipes yet
        </Button>
        <Text id="show-recipes-hint" size="sm" c="dimmed" ta="center">
          No recipe matches these ingredients. Add a few more to see suggestions.
        </Text>
      </Stack>
    )
  }

  return (
    <Stack gap={8}>
      <Button
        size="md"
        fullWidth
        loading={firstPage === undefined && !suggestions.isError}
        onClick={onClick}
        aria-describedby={firstPage ? 'show-recipes-hint' : undefined}
      >
        Show recipes
      </Button>
      {firstPage && (
        <Text id="show-recipes-hint" size="sm" c="dimmed" ta="center">
          {readySummary(firstPage.counts)}
        </Text>
      )}
    </Stack>
  )
}
