import { ActionIcon, Alert, Badge, Box, Button, Group, Loader, Modal, Rating, SimpleGrid, Stack, Text, Title } from '@mantine/core'
import { useMediaQuery } from '@mantine/hooks'
import type { Ingredient, LineStatus, RecipeCard, RecipeDetails } from './api.ts'
import { formatDuration, formatRating, missingLabel } from './format.ts'
import { RecipeImage } from './RecipeImage.tsx'
import { useRecipeDetails } from './useRecipeDetails.ts'

type RecipeModalProps = {
  recipe: RecipeCard | null
  ingredients: Ingredient[]
  pantry: boolean
  onClose: () => void
}

export function RecipeModal({ recipe, ingredients, pantry, onClose }: RecipeModalProps) {
  const fullScreen = useMediaQuery('(max-width: 47.99em)', false, { getInitialValueInEffect: false })
  const details = useRecipeDetails(recipe?.id ?? null, ingredients, pantry)

  return (
    <Modal.Root
      opened={recipe !== null}
      onClose={onClose}
      fullScreen={fullScreen}
      size={640}
      radius={fullScreen ? 0 : 'md'}
      transitionProps={{ duration: 150 }}
    >
      <Modal.Overlay />
      <Modal.Content>
        <Modal.Body p={0}>
      {recipe && (
        <>
          <Box pos="relative">
            <RecipeImage src={recipe.image_url} height={240} />
            <ActionIcon
              variant="white"
              color="dark"
              radius="xl"
              size={36}
              pos="absolute"
              top={12}
              right={12}
              onClick={onClose}
              aria-label="Close"
              style={{ boxShadow: 'var(--mantine-shadow-xs)' }}
            >
              ✕
            </ActionIcon>
          </Box>
          <Stack gap="lg" p="lg">
            <Stack gap={10}>
              <Badge color={recipe.missing_count === 0 ? 'teal' : 'red'} variant="light">
                {missingLabel(recipe.missing_count)}
              </Badge>
              <Modal.Title component="h1" fz={26} fw={700} lh={1.3}>
                {recipe.title}
              </Modal.Title>
              <Group gap="md" c="dimmed">
                <Group gap={6} role="img" aria-label={`Rated ${formatRating(recipe.rating)} out of 5`}>
                  <Rating value={recipe.rating} fractions={4} readOnly size="sm" aria-hidden />
                  <Text size="sm" fw={600} c="dark" aria-hidden>
                    {formatRating(recipe.rating)}
                  </Text>
                </Group>
                {recipe.raw_category && <Text size="sm">{recipe.raw_category}</Text>}
                {details.data?.author && <Text size="sm">by {details.data.author}</Text>}
              </Group>
            </Stack>
            {details.isPending && (
              <Group justify="center" py="xl">
                <Loader size="sm" aria-label="Loading recipe" />
              </Group>
            )}
            {details.isError && (
              <Alert color="red" title="Recipe unavailable">
                We couldn't load this recipe right now. Please try again in a moment.
              </Alert>
            )}
            {details.data && <DetailsBody details={details.data} />}
            <Group justify="flex-end">
              <Button variant="default" onClick={onClose}>
                Back to results
              </Button>
            </Group>
          </Stack>
        </>
      )}
        </Modal.Body>
      </Modal.Content>
    </Modal.Root>
  )
}

function DetailsBody({ details }: { details: RecipeDetails }) {
  const times = [
    { label: 'Prep', minutes: details.prep_time },
    { label: 'Cook', minutes: details.cook_time },
    { label: 'Total', minutes: details.total_time },
  ].filter((time): time is { label: string; minutes: number } => time.minutes !== null && time.minutes > 0)

  return (
    <>
      {times.length > 0 && (
        <SimpleGrid cols={times.length} spacing="sm">
          {times.map(({ label, minutes }) => (
            <Box key={label} p="sm" bg="gray.0" style={{ borderRadius: 'var(--mantine-radius-md)' }}>
              <Text size="xs" c="dimmed">
                {label}
              </Text>
              <Text fw={600}>{formatDuration(minutes)}</Text>
            </Box>
          ))}
        </SimpleGrid>
      )}
      <Stack gap={8} component="section" aria-labelledby="ingredients-title">
        <Group justify="space-between" align="baseline">
          <Title order={2} fz="lg" id="ingredients-title">
            Ingredients
          </Title>
          {details.known_count > 0 && (
            <Text size="sm" c="dimmed">
              {details.have_count} of {details.known_count} in your kitchen
            </Text>
          )}
        </Group>
        <Box component="ul" m={0} p={0} style={{ listStyle: 'none' }}>
          {details.ingredients.map((line, position) => (
            <IngredientLine key={position} text={line.text} status={line.status} />
          ))}
        </Box>
      </Stack>
    </>
  )
}

const STATUS_DISPLAY: Record<LineStatus, { icon: string; label: string; tag: string | null; color: string; bg: string; border?: string }> = {
  have: { icon: '✓', label: 'You have it', tag: null, color: 'teal.8', bg: 'teal.0' },
  missing: { icon: '', label: 'Missing', tag: 'Missing', color: 'red.8', bg: 'transparent', border: '1.5px dashed var(--mantine-color-red-8)' },
  pantry: { icon: '✓', label: 'Pantry basic', tag: 'Pantry', color: 'gray.7', bg: 'gray.1' },
  other: { icon: '•', label: 'Not checked', tag: 'Not checked', color: 'gray.5', bg: 'transparent' },
}

function IngredientLine({ text, status }: { text: string; status: LineStatus }) {
  const display = STATUS_DISPLAY[status]
  return (
    <Group
      component="li"
      gap="sm"
      wrap="nowrap"
      py={9}
      data-status={status}
      style={{ borderBottom: '1px solid var(--mantine-color-gray-1)' }}
    >
      <Box
        w={22}
        h={22}
        bg={display.bg}
        c={display.color}
        role="img"
        aria-label={display.label}
        style={{
          flex: 'none',
          borderRadius: '50%',
          border: display.border,
          display: 'flex',
          alignItems: 'center',
          justifyContent: 'center',
          fontSize: 13,
          fontWeight: 700,
        }}
      >
        <span aria-hidden>{display.icon}</span>
      </Box>
      <Text fz={15} lh={1.45} style={{ flex: 1 }}>
        {text}
      </Text>
      {display.tag && (
        <Text size="xs" fw={600} c={display.color}>
          {display.tag}
        </Text>
      )}
    </Group>
  )
}
