import { AppShell, Container, Flex, Group, Paper, Stack, Text, ThemeIcon, Title, UnstyledButton } from '@mantine/core'
import { useState } from 'react'
import type { Ingredient } from './api.ts'
import { IngredientsPanel } from './IngredientsPanel.tsx'
import { PantrySwitch } from './PantrySwitch.tsx'
import { QuickAdd } from './QuickAdd.tsx'
import { ResultsScreen } from './ResultsScreen.tsx'
import { ShowRecipesButton } from './ShowRecipesButton.tsx'

type Screen = 'home' | 'results'

function App() {
  const [screen, setScreen] = useState<Screen>('home')
  const [ingredients, setIngredients] = useState<Ingredient[]>([])
  const [pantry, setPantry] = useState(true)

  const addIngredient = (ingredient: Ingredient) =>
    setIngredients((current) =>
      current.some((existing) => existing.id === ingredient.id) ? current : [...current, ingredient],
    )
  const removeIngredient = (ingredient: Ingredient) =>
    setIngredients((current) => current.filter((existing) => existing.id !== ingredient.id))

  const panel = (
    <IngredientsPanel
      ingredients={ingredients}
      onAdd={addIngredient}
      onRemove={removeIngredient}
      onClear={() => setIngredients([])}
    />
  )

  return (
    <AppShell header={{ height: 60 }} bg="gray.0">
      <AppShell.Header px="lg">
        <Group h="100%">
          <UnstyledButton onClick={() => setScreen('home')} aria-label="It's dinner time! home">
            <Group gap="sm">
              <ThemeIcon size={32} radius="md" aria-hidden>
                🍲
              </ThemeIcon>
              <Text fw={700} size="lg">
                It's dinner time!
              </Text>
            </Group>
          </UnstyledButton>
        </Group>
      </AppShell.Header>
      <AppShell.Main>
        {screen === 'home' ? (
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
                  {panel}
                  <QuickAdd ingredients={ingredients} onAdd={addIngredient} />
                  <PantrySwitch checked={pantry} onChange={setPantry} />
                  <ShowRecipesButton ingredients={ingredients} pantry={pantry} onClick={() => setScreen('results')} />
                </Stack>
              </Paper>
            </Stack>
          </Container>
        ) : (
          <Container size={1240} py="lg">
            <Flex gap="lg" align="flex-start" direction={{ base: 'column', sm: 'row' }}>
              <Paper
                withBorder
                radius="md"
                p="md"
                w={{ base: '100%', sm: 320 }}
                pos={{ base: 'static', sm: 'sticky' }}
                top={76}
                mah={{ sm: 'calc(100dvh - 92px)' }}
                style={{ flex: 'none', overflowY: 'auto', zIndex: 1 }}
              >
                <Stack gap="md">
                  {panel}
                  <PantrySwitch checked={pantry} onChange={setPantry} />
                </Stack>
              </Paper>
              <div style={{ flex: 1, minWidth: 0, width: '100%' }}>
                <ResultsScreen ingredients={ingredients} pantry={pantry} />
              </div>
            </Flex>
          </Container>
        )}
      </AppShell.Main>
    </AppShell>
  )
}

export default App
