import { Paper, Stack, Text, Title } from '@mantine/core'
import type { Ingredient } from './api.ts'
import { recipeCountLabel } from './format.ts'
import { useRecipeSuggestions } from './useRecipeSuggestions.ts'

type ResultsScreenProps = {
  ingredients: Ingredient[]
  pantry: boolean
}

export function ResultsScreen({ ingredients, pantry }: ResultsScreenProps) {
  const suggestions = useRecipeSuggestions(ingredients, pantry)

  if (ingredients.length === 0) {
    return (
      <Paper withBorder radius="md" p="xl" ta="center">
        <Text c="dimmed">Add at least one ingredient to see recipes.</Text>
      </Paper>
    )
  }

  return (
    <Stack gap="lg">
      <Title order={1} fz={26}>
        {suggestions.data && !suggestions.isPlaceholderData
          ? `${recipeCountLabel(suggestions.data.total)} for your ingredients`
          : 'Recipes for your ingredients'}
      </Title>
    </Stack>
  )
}
