import { AppShell, Container, Group, Paper, Stack, Text, ThemeIcon, Title } from '@mantine/core'
import { useState } from 'react'
import type { Ingredient } from './api.ts'
import { IngredientsPanel } from './IngredientsPanel.tsx'
import { PantrySwitch } from './PantrySwitch.tsx'
import { QuickAdd } from './QuickAdd.tsx'

function App() {
  const [ingredients, setIngredients] = useState<Ingredient[]>([])
  const [pantry, setPantry] = useState(true)

  const addIngredient = (ingredient: Ingredient) =>
    setIngredients((current) =>
      current.some((existing) => existing.id === ingredient.id) ? current : [...current, ingredient],
    )
  const removeIngredient = (ingredient: Ingredient) =>
    setIngredients((current) => current.filter((existing) => existing.id !== ingredient.id))

  return (
    <AppShell header={{ height: 60 }} bg="gray.0">
      <AppShell.Header px="lg">
        <Group h="100%" gap="sm">
          <ThemeIcon size={32} radius="md" aria-hidden>
            🍲
          </ThemeIcon>
          <Text fw={700} size="lg">
            It's dinner time!
          </Text>
        </Group>
      </AppShell.Header>
      <AppShell.Main>
        <Container size={680} py={72}>
          <Stack gap="xl">
            <Stack gap="xs" ta="center">
              <Title order={1}>What's in your fridge?</Title>
              <Text size="lg" c="dimmed">
                Add what you have. We'll find recipes you can cook now, or with just one more thing.
              </Text>
            </Stack>
            <Paper withBorder shadow="xs" radius="md" p="lg">
              <Stack gap="lg">
                <IngredientsPanel
                  ingredients={ingredients}
                  onAdd={addIngredient}
                  onRemove={removeIngredient}
                  onClear={() => setIngredients([])}
                />
                <QuickAdd ingredients={ingredients} onAdd={addIngredient} />
                <PantrySwitch checked={pantry} onChange={setPantry} />
              </Stack>
            </Paper>
          </Stack>
        </Container>
      </AppShell.Main>
    </AppShell>
  )
}

export default App
