import { Alert, Badge, Box, Button, Group, Paper, Stack, Text, Title } from '@mantine/core'
import { useState } from 'react'
import type { Ingredient, RecipeCard as Recipe } from './api.ts'
import { almostReadyCount, readyTitle } from './format.ts'
import { RecipeCard } from './RecipeCard.tsx'
import { RecipeModal } from './RecipeModal.tsx'
import { useRecipeSuggestions } from './useRecipeSuggestions.ts'

const SECTIONS = [
  { missingCount: 0, title: 'Ready to cook' },
  { missingCount: 1, title: 'Missing 1 ingredient' },
  { missingCount: 2, title: 'Missing 2 ingredients' },
] as const

type ResultsScreenProps = {
  ingredients: Ingredient[]
  pantry: boolean
}

export function ResultsScreen({ ingredients, pantry }: ResultsScreenProps) {
  const suggestions = useRecipeSuggestions(ingredients, pantry)
  const [openRecipe, setOpenRecipe] = useState<Recipe | null>(null)

  if (ingredients.length === 0) {
    return (
      <Paper withBorder radius="md" p="xl" ta="center">
        <Text c="dimmed">Add at least one ingredient to see recipes.</Text>
      </Paper>
    )
  }

  const pages = suggestions.data?.pages ?? []
  const firstPage = pages[0]
  const recipes = pages.flatMap((page) => page.recipes)
  const stale = suggestions.isPlaceholderData
  const summary = firstPage && !stale && firstPage.total > 0 ? firstPage.counts : undefined
  const almostReady = summary ? almostReadyCount(summary) : 0

  return (
    <Stack gap="lg">
      <Stack gap={4}>
        <Title order={1} fz={26}>
          {summary ? readyTitle(summary) : 'Recipes for your ingredients'}
        </Title>
        {almostReady > 0 && <Text c="dimmed">{almostReady} more missing 1 or 2 ingredients.</Text>}
        <Text size="sm" c="dimmed">
          Fewest missing ingredients first, then highest rated.
        </Text>
      </Stack>

      {suggestions.isError && (
        <Alert color="red" title="Recipes are unavailable">
          We couldn't load recipes right now. Please try again in a moment.
        </Alert>
      )}

      {firstPage && !stale && firstPage.total === 0 && <NoRecipes />}

      <Stack gap="xl" style={{ opacity: stale ? 0.5 : 1 }} aria-busy={stale}>
        {firstPage &&
          SECTIONS.map(({ missingCount, title }) => {
            const sectionRecipes = recipes.filter((recipe) => recipe.missing_count === missingCount)
            if (sectionRecipes.length === 0) return null
            return (
              <RecipeSection
                key={missingCount}
                title={title}
                count={firstPage.counts[String(missingCount) as '0' | '1' | '2']}
                recipes={sectionRecipes}
                onOpen={setOpenRecipe}
              />
            )
          })}
      </Stack>

      {suggestions.hasNextPage && !stale && (
        <Button
          variant="default"
          style={{ alignSelf: 'center' }}
          loading={suggestions.isFetchingNextPage}
          onClick={() => suggestions.fetchNextPage()}
        >
          Show more
        </Button>
      )}

      <RecipeModal recipe={openRecipe} ingredients={ingredients} pantry={pantry} onClose={() => setOpenRecipe(null)} />
    </Stack>
  )
}

function NoRecipes() {
  return (
    <Paper withBorder radius="md" p="xl" ta="center">
      <Stack gap="xs" align="center">
        <Text fz={32} lh={1} aria-hidden>
          🥕
        </Text>
        <Title order={2} fz="lg">
          No recipe matches your ingredients yet
        </Title>
        <Text c="dimmed" maw={420}>
          Every recipe needs more than 2 ingredients you don't have. Add a few more ingredients to see suggestions.
        </Text>
      </Stack>
    </Paper>
  )
}

function RecipeSection({
  title,
  count,
  recipes,
  onOpen,
}: {
  title: string
  count: number
  recipes: Recipe[]
  onOpen: (recipe: Recipe) => void
}) {
  const headingId = `section-${title.toLowerCase().replaceAll(' ', '-')}`
  return (
    <Stack gap="sm" component="section" aria-labelledby={headingId}>
      <Group gap="xs">
        <Title order={2} fz="lg" id={headingId}>
          {title}
        </Title>
        <Badge color="gray" variant="light" aria-label={`${count} recipes`}>
          {count}
        </Badge>
      </Group>
      <Box style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fill, minmax(240px, 1fr))', gap: 16 }}>
        {recipes.map((recipe) => (
          <RecipeCard key={recipe.id} recipe={recipe} onOpen={onOpen} />
        ))}
      </Box>
    </Stack>
  )
}
