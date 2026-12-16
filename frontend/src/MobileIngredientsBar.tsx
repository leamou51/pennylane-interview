import { Box, Button, Drawer, Group, Paper, Stack, Text } from '@mantine/core'
import { useDisclosure } from '@mantine/hooks'
import type { ReactNode } from 'react'
import type { Ingredient } from './api.ts'

type MobileIngredientsBarProps = {
  ingredients: Ingredient[]
  children: ReactNode
}

const DRAWER_STYLES = { content: { flex: '0 0 auto', height: 'auto', maxHeight: '90dvh' } }

export function MobileIngredientsBar({ ingredients, children }: MobileIngredientsBarProps) {
  const [opened, { open, close }] = useDisclosure(false)
  const count = ingredients.length

  return (
    <>
      <Box pos="sticky" top={60} py="xs" mt="-xs" bg="gray.0" style={{ zIndex: 'var(--mantine-z-index-app)' }}>
        <Paper withBorder radius="md" px="md" py="sm">
          <Group justify="space-between" wrap="nowrap" gap="sm">
            <Stack gap={0} style={{ minWidth: 0 }}>
              <Text size="sm" fw={600}>
                {count} {count === 1 ? 'ingredient' : 'ingredients'}
              </Text>
              <Text size="xs" c="dimmed" truncate>
                {count === 0 ? 'Add what you have' : ingredients.map((ingredient) => ingredient.name).join(', ')}
              </Text>
            </Stack>
            <Button variant="light" size="sm" onClick={open} style={{ flex: 'none' }}>
              Edit
            </Button>
          </Group>
        </Paper>
      </Box>
      <Drawer
        opened={opened}
        onClose={close}
        position="bottom"
        title="Edit ingredients"
        radius="md"
        styles={DRAWER_STYLES}
      >
        <Stack gap="md" pb="md">
          {children}
          <Button fullWidth onClick={close}>
            Done
          </Button>
        </Stack>
      </Drawer>
    </>
  )
}
