import { Button, Combobox, Group, Highlight, Pill, PillsInput, Stack, Text, useCombobox } from '@mantine/core'
import { useState } from 'react'
import type { Ingredient } from './api.ts'
import { useIngredientSearch } from './useIngredientSearch.ts'

type IngredientsPanelProps = {
  ingredients: Ingredient[]
  onAdd: (ingredient: Ingredient) => void
  onRemove: (ingredient: Ingredient) => void
  onClear: () => void
}

export function IngredientsPanel({ ingredients, onAdd, onRemove, onClear }: IngredientsPanelProps) {
  const combobox = useCombobox({ onDropdownClose: () => combobox.resetSelectedOption() })
  const [input, setInput] = useState('')
  const { query, results, noMatch, failed } = useIngredientSearch(input)

  const selectOption = (value: string) => {
    const ingredient = results.find((result) => String(result.id) === value)
    if (ingredient) onAdd(ingredient)
    setInput('')
    combobox.closeDropdown()
  }

  return (
    <Stack gap={6}>
      <Group justify="space-between" align="center" mih={28}>
        <Text component="label" htmlFor="ingredient-input" size="sm" fw={500}>
          My ingredients
        </Text>
        {ingredients.length > 0 && (
          <Button variant="subtle" color="gray" size="compact-sm" onClick={onClear}>
            Clear all
          </Button>
        )}
      </Group>
      <Combobox store={combobox} onOptionSubmit={selectOption}>
        <Combobox.DropdownTarget>
          <PillsInput id="ingredient-input" size="md" onClick={() => combobox.openDropdown()}>
            <Pill.Group>
              {ingredients.map((ingredient) => (
                <Pill
                  key={ingredient.id}
                  size="md"
                  withRemoveButton
                  onRemove={() => onRemove(ingredient)}
                  removeButtonProps={{ 'aria-label': `Remove ${ingredient.name}`, 'aria-hidden': false, tabIndex: 0 }}
                >
                  {ingredient.name}
                </Pill>
              ))}
              <Combobox.EventsTarget>
                <PillsInput.Field
                  value={input}
                  placeholder="Add an ingredient…"
                  onChange={(event) => {
                    setInput(event.currentTarget.value)
                    combobox.openDropdown()
                    combobox.updateSelectedOptionIndex()
                  }}
                  onFocus={() => combobox.openDropdown()}
                  onBlur={() => combobox.closeDropdown()}
                />
              </Combobox.EventsTarget>
            </Pill.Group>
          </PillsInput>
        </Combobox.DropdownTarget>
        <Combobox.Dropdown hidden={query === '' || (results.length === 0 && !noMatch && !failed)}>
          <Combobox.Options aria-label="Matching ingredients">
            {results.map((ingredient) => (
              <Combobox.Option key={ingredient.id} value={String(ingredient.id)}>
                <Highlight
                  highlight={query}
                  size="sm"
                  highlightStyles={{ backgroundColor: 'transparent', color: 'inherit', fontWeight: 700 }}
                >
                  {ingredient.name}
                </Highlight>
              </Combobox.Option>
            ))}
            {noMatch && (
              <Combobox.Empty>
                No ingredient matches “{query}”. None of our recipes use it yet.
              </Combobox.Empty>
            )}
            {failed && <Combobox.Empty>Ingredient search is unavailable. Please try again.</Combobox.Empty>}
          </Combobox.Options>
        </Combobox.Dropdown>
      </Combobox>
      <Text size="xs" c="dimmed">
        Start typing, then pick from the list.
      </Text>
    </Stack>
  )
}
