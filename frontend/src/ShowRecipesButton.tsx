import { Button, Stack, Text } from '@mantine/core'
import type { Ingredient } from './api.ts'
import { recipeCountLabel } from './format.ts'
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

  const total = suggestions.isPlaceholderData ? undefined : suggestions.data?.pages[0]?.total
  if (total === 0) {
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
    <Button size="md" fullWidth loading={total === undefined && !suggestions.isError} onClick={onClick}>
      {total === undefined ? 'Show recipes' : `Show ${recipeCountLabel(total)}`}
    </Button>
  )
}
