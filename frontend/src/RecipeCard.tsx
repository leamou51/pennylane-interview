import { Badge, Card, Group, Rating, Stack, Text, Title, UnstyledButton } from '@mantine/core'
import type { RecipeCard as Recipe } from './api.ts'
import { formatDuration, formatRating, otherItemsLabel } from './format.ts'
import { RecipeImage } from './RecipeImage.tsx'

const WRAPPING_BADGE = { root: { height: 'auto', paddingBlock: 3 }, label: { whiteSpace: 'normal' as const } }

export function RecipeCard({ recipe, onOpen }: { recipe: Recipe; onOpen: (recipe: Recipe) => void }) {
  const rating = formatRating(recipe.rating)

  return (
    <Card withBorder shadow="xs" radius="md" padding={0} component="article" aria-label={recipe.title}>
      <UnstyledButton
        onClick={() => onOpen(recipe)}
        aria-label={`View ${recipe.title}`}
        h="100%"
        style={{ display: 'flex', flexDirection: 'column', justifyContent: 'flex-start' }}
      >
      <Card.Section>
        <RecipeImage src={recipe.image_url} height={150} />
      </Card.Section>
      <Stack gap={10} p="md">
        <Group gap="xs" align="center">
          {recipe.missing_count === 0 ? (
            <Badge color="teal" variant="light">
              Ready to cook
            </Badge>
          ) : (
            <Badge color="red" variant="light" styles={WRAPPING_BADGE}>
              Missing: {recipe.missing.join(', ')}
            </Badge>
          )}
          {recipe.other_count > 0 && (
            <Text size="xs" c="dimmed">
              {otherItemsLabel(recipe.other_count)}
            </Text>
          )}
        </Group>
        <Title order={3} fz="md" lh={1.35}>
          {recipe.title}
        </Title>
        <Group gap={6} role="img" aria-label={`Rated ${rating} out of 5`}>
          <Rating value={recipe.rating} fractions={4} readOnly size="xs" aria-hidden />
          <Text size="sm" fw={600} aria-hidden>
            {rating}
          </Text>
        </Group>
        {(recipe.total_time !== null || recipe.raw_category) && (
          <Group gap="md" c="dimmed">
            {recipe.total_time !== null && (
              <Text size="sm">
                <span aria-hidden>⏱ </span>
                {formatDuration(recipe.total_time)}
              </Text>
            )}
            {recipe.raw_category && <Text size="sm">{recipe.raw_category}</Text>}
          </Group>
        )}
      </Stack>
      </UnstyledButton>
    </Card>
  )
}
