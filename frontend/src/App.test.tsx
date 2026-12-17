import { screen, waitFor, within } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import { beforeEach, describe, expect, it, vi } from 'vitest'
import type { IngredientMatch } from './api.ts'
import App from './App.tsx'
import { renderWithProviders } from './test/render.tsx'

const VOCABULARY = [
  { id: 1, name: 'tomato', aliases: [] as string[] },
  { id: 2, name: 'tomato sauce', aliases: [] as string[] },
  { id: 3, name: 'potato', aliases: [] as string[] },
  { id: 4, name: 'bacon', aliases: [] as string[] },
  { id: 5, name: 'egg', aliases: [] as string[] },
  { id: 6, name: 'eggplant', aliases: [] as string[] },
  { id: 7, name: 'chicken', aliases: [] as string[] },
  { id: 8, name: 'chicken breast', aliases: [] as string[] },
  { id: 9, name: 'rice', aliases: [] as string[] },
  { id: 10, name: 'pasta', aliases: ['spaghetti', 'penne'] },
  { id: 11, name: 'onion', aliases: [] as string[] },
  { id: 12, name: 'garlic', aliases: [] as string[] },
  { id: 13, name: 'cheddar cheese', aliases: [] as string[] },
  { id: 14, name: 'yeast', aliases: [] as string[] },
  { id: 15, name: 'milk', aliases: [] as string[] },
]

function jsonResponse(body: unknown) {
  return new Response(JSON.stringify(body), { headers: { 'Content-Type': 'application/json' } })
}

function showRecipesButton() {
  return screen.getByRole('button', { name: 'Show recipes' })
}

async function clickShowRecipes(user: ReturnType<typeof userEvent.setup>) {
  await waitFor(() => expect(showRecipesButton()).toHaveAccessibleDescription(/ready to cook/))
  await user.click(showRecipesButton())
}

function mockIngredientSearch() {
  return vi.spyOn(globalThis, 'fetch').mockImplementation(async (input) => {
    const url = new URL(String(input), 'http://localhost')
    if (url.pathname === '/api/recipes') {
      if (url.searchParams.getAll('ingredient_ids[]').includes('14'))
        return jsonResponse({ recipes: [], counts: { 0: 0, 1: 0, 2: 0 }, total: 0, page: 1 })
      if (url.searchParams.get('pantry') === 'true')
        return jsonResponse({ recipes: [], counts: { 0: 1, 1: 2, 2: 0 }, total: 3, page: 1 })
      return jsonResponse({ recipes: [], counts: { 0: 0, 1: 1, 2: 0 }, total: 1, page: 1 })
    }
    const query = url.searchParams.get('q') ?? ''
    const text = query.toLowerCase()
    const results = VOCABULARY.flatMap(({ id, name, aliases }): IngredientMatch[] => {
      if (name.includes(text)) return [{ id, name, matched_alias: null }]
      const alias = aliases.find((candidate) => candidate.includes(text))
      return alias ? [{ id, name, matched_alias: alias }] : []
    })
    return jsonResponse(results)
  })
}

function emulateWideScreen() {
  vi.spyOn(window, 'matchMedia').mockImplementation(
    (query: string) =>
      ({
        matches: query.includes('min-width'),
        media: query,
        onchange: null,
        addListener: () => {},
        removeListener: () => {},
        addEventListener: () => {},
        removeEventListener: () => {},
        dispatchEvent: () => false,
      }) as MediaQueryList,
  )
}

const input = () => screen.getByLabelText('My ingredients')
const pillNames = () =>
  screen.queryAllByRole('button', { name: /^Remove / }).map((button) => button.getAttribute('aria-label')?.replace('Remove ', ''))

const searchCalls = (fetchMock: ReturnType<typeof mockIngredientSearch>, query: string) =>
  fetchMock.mock.calls.filter(([url]) => url === `/api/ingredients?q=${encodeURIComponent(query)}`)

const recipeCalls = (fetchMock: ReturnType<typeof mockIngredientSearch>) =>
  fetchMock.mock.calls.map(([url]) => String(url)).filter((url) => url.startsWith('/api/recipes'))

async function addIngredient(user: ReturnType<typeof userEvent.setup>, typed: string, option: string) {
  await user.type(input(), typed)
  const listbox = await screen.findByRole('listbox')
  await user.click(await within(listbox).findByRole('option', { name: option }))
}

describe('My ingredients panel', () => {
  let fetchMock: ReturnType<typeof mockIngredientSearch>

  beforeEach(() => {
    fetchMock = mockIngredientSearch()
  })

  it('adds the selected suggestion and clears the input', async () => {
    const user = userEvent.setup()
    renderWithProviders(<App />)

    await addIngredient(user, 'to', 'tomato')

    expect(pillNames()).toEqual(['tomato'])
    expect(input()).toHaveValue('')
    expect(fetchMock).toHaveBeenCalledWith('/api/ingredients?q=to', expect.anything())
  })

  it('debounces the search while the user types', async () => {
    const user = userEvent.setup()
    renderWithProviders(<App />)

    await user.type(input(), 'tomato')
    await screen.findByRole('option', { name: 'tomato' })
    expect(screen.getAllByRole('option').map((option) => option.textContent)).toEqual(['tomato', 'tomato sauce'])

    expect(searchCalls(fetchMock, 'tomato')).toHaveLength(1)
    expect(searchCalls(fetchMock, 'tom')).toHaveLength(0)
  })

  it('reuses a search already made instead of requesting it again', async () => {
    const user = userEvent.setup()
    renderWithProviders(<App />)

    await addIngredient(user, 'bacon', 'bacon')
    await addIngredient(user, 'bacon', 'bacon')

    expect(searchCalls(fetchMock, 'bacon')).toHaveLength(1)
  })

  it('shows the alias that matched and adds the ingredient under its name', async () => {
    const user = userEvent.setup()
    renderWithProviders(<App />)

    await user.type(input(), 'spag')
    await user.click(await screen.findByRole('option', { name: 'pasta (spaghetti)' }))

    expect(pillNames()).toEqual(['pasta'])
  })

  it('does not duplicate an ingredient already in the list', async () => {
    const user = userEvent.setup()
    renderWithProviders(<App />)

    await addIngredient(user, 'tomato', 'tomato')
    await addIngredient(user, 'tomato', 'tomato')

    expect(pillNames()).toEqual(['tomato'])
  })

  it('says that nothing matches an unknown ingredient and adds nothing', async () => {
    const user = userEvent.setup()
    renderWithProviders(<App />)

    await user.type(input(), 'durian')

    expect(await screen.findByText('No ingredient matches “durian”. None of our recipes use it yet.')).toBeVisible()
    await user.keyboard('{Enter}')
    expect(pillNames()).toEqual([])
  })

  it('removes one ingredient', async () => {
    const user = userEvent.setup()
    renderWithProviders(<App />)
    await addIngredient(user, 'bac', 'bacon')
    await addIngredient(user, 'egg', 'egg')

    await user.click(screen.getByRole('button', { name: 'Remove bacon' }))

    expect(pillNames()).toEqual(['egg'])
  })

  it('clears the whole list', async () => {
    const user = userEvent.setup()
    renderWithProviders(<App />)
    expect(screen.queryByRole('button', { name: 'Clear all' })).not.toBeInTheDocument()
    await addIngredient(user, 'bac', 'bacon')
    await addIngredient(user, 'egg', 'egg')

    await user.click(screen.getByRole('button', { name: 'Clear all' }))

    expect(pillNames()).toEqual([])
    await waitFor(() => expect(screen.queryByRole('button', { name: 'Clear all' })).not.toBeInTheDocument())
  })

  it('shows a message when the search fails', async () => {
    fetchMock.mockResolvedValue(new Response('', { status: 500 }))
    vi.spyOn(console, 'error').mockImplementation(() => {})
    const user = userEvent.setup()
    renderWithProviders(<App />)

    await user.type(input(), 'egg')

    expect(await screen.findByText('Ingredient search is unavailable. Please try again.')).toBeVisible()
  })
})

describe('Quick add', () => {
  beforeEach(() => {
    mockIngredientSearch()
  })

  it('adds a common ingredient in one click and stops offering it', async () => {
    const user = userEvent.setup()
    renderWithProviders(<App />)
    expect(await screen.findByText('Not sure where to start? Pick a few')).toBeVisible()

    await user.click(await screen.findByRole('button', { name: 'egg' }))

    expect(pillNames()).toEqual(['egg'])
    expect(screen.queryByRole('button', { name: 'egg' })).not.toBeInTheDocument()
    expect(screen.getByText('Quick add')).toBeVisible()
  })

  it('stops offering an ingredient added through the autocomplete, and offers it again once removed', async () => {
    const user = userEvent.setup()
    renderWithProviders(<App />)
    await screen.findByRole('button', { name: 'rice' })

    await addIngredient(user, 'rice', 'rice')
    expect(screen.queryByRole('button', { name: 'rice' })).not.toBeInTheDocument()

    await user.click(screen.getByRole('button', { name: 'Remove rice' }))
    expect(screen.getByRole('button', { name: 'rice' })).toBeVisible()
  })

  it('offers the whole fixed list on first visit', async () => {
    renderWithProviders(<App />)

    for (const name of ['egg', 'milk', 'chicken breast', 'tomato', 'pasta', 'rice']) {
      expect(await screen.findByRole('button', { name })).toBeVisible()
    }
    expect(screen.queryByRole('button', { name: 'onion' })).not.toBeInTheDocument()
  })
})

describe('Pantry basics switch', () => {
  beforeEach(() => {
    mockIngredientSearch()
  })

  it('is on by default and lists what it covers', () => {
    renderWithProviders(<App />)

    expect(screen.getByRole('switch', { name: /I have the pantry basics/ })).toBeChecked()
    expect(screen.getByText(/Salt, pepper and spices, oil, butter, flour, sugar and water/)).toBeVisible()
  })

  it('is on again after a reload', async () => {
    const user = userEvent.setup()
    const { unmount } = renderWithProviders(<App />)
    await user.click(screen.getByRole('switch', { name: /I have the pantry basics/ }))
    expect(screen.getByRole('switch', { name: /I have the pantry basics/ })).not.toBeChecked()

    unmount()
    renderWithProviders(<App />)

    expect(screen.getByRole('switch', { name: /I have the pantry basics/ })).toBeChecked()
  })
})

describe('Show recipes', () => {
  let fetchMock: ReturnType<typeof mockIngredientSearch>

  beforeEach(() => {
    fetchMock = mockIngredientSearch()
  })

  it('invites the user to add an ingredient on first visit, without requesting recipes', async () => {
    renderWithProviders(<App />)
    await screen.findByRole('button', { name: 'egg' })

    expect(screen.getByRole('button', { name: 'Show recipes' })).toBeDisabled()
    expect(screen.getByText('Add at least one ingredient to see recipes.')).toBeVisible()
    expect(recipeCalls(fetchMock)).toEqual([])
  })

  it('tells apart ready recipes from recipes missing ingredients, following the pantry switch', async () => {
    const user = userEvent.setup()
    renderWithProviders(<App />)

    await user.click(await screen.findByRole('button', { name: 'egg' }))
    await waitFor(() =>
      expect(showRecipesButton()).toHaveAccessibleDescription('1 ready to cook · 2 missing 1 or 2 ingredients'),
    )
    expect(showRecipesButton()).toBeEnabled()
    expect(recipeCalls(fetchMock)).toEqual(['/api/recipes?ingredient_ids%5B%5D=5&pantry=true&page=1'])

    await user.click(screen.getByRole('switch', { name: /I have the pantry basics/ }))
    await waitFor(() =>
      expect(showRecipesButton()).toHaveAccessibleDescription('None ready to cook yet · 1 missing 1 or 2 ingredients'),
    )
    expect(showRecipesButton()).toBeEnabled()
    expect(recipeCalls(fetchMock)).toContain('/api/recipes?ingredient_ids%5B%5D=5&pantry=false&page=1')
  })

  it('sends no recipe request once the list is cleared', async () => {
    const user = userEvent.setup()
    renderWithProviders(<App />)
    await user.click(await screen.findByRole('button', { name: 'egg' }))
    await waitFor(() => expect(showRecipesButton()).toHaveAccessibleDescription(/ready to cook/))
    const callsBefore = recipeCalls(fetchMock).length

    await user.click(screen.getByRole('button', { name: 'Clear all' }))
    await user.click(screen.getByRole('switch', { name: /I have the pantry basics/ }))

    expect(screen.getByRole('button', { name: 'Show recipes' })).toBeDisabled()
    expect(recipeCalls(fetchMock)).toHaveLength(callsBefore)
  })

  it('opens the results screen with the panel beside the list on a wide screen', async () => {
    emulateWideScreen()
    const user = userEvent.setup()
    renderWithProviders(<App />)
    await user.click(await screen.findByRole('button', { name: 'egg' }))

    await clickShowRecipes(user)

    expect(screen.getByRole('heading', { name: '1 recipe ready to cook' })).toBeVisible()
    expect(screen.getByText('2 more missing 1 or 2 ingredients.')).toBeVisible()
    expect(pillNames()).toEqual(['egg'])
    expect(screen.queryByRole('button', { name: 'Edit' })).not.toBeInTheDocument()
  })
})

describe('No recipe for the list', () => {
  beforeEach(() => {
    mockIngredientSearch()
  })

  it('disables the button and invites adding ingredients on the home screen', async () => {
    const user = userEvent.setup()
    renderWithProviders(<App />)

    await addIngredient(user, 'yea', 'yeast')

    const button = await screen.findByRole('button', { name: 'No recipes yet' })
    expect(button).toBeDisabled()
    expect(button).toHaveAccessibleDescription('No recipe matches these ingredients. Add a few more to see suggestions.')
  })
})

describe('Mobile ingredients bar', () => {
  beforeEach(() => {
    mockIngredientSearch()
  })

  async function openResults(user: ReturnType<typeof userEvent.setup>) {
    renderWithProviders(<App />)
    await user.click(await screen.findByRole('button', { name: 'egg' }))
    await user.click(await screen.findByRole('button', { name: 'milk' }))
    await clickShowRecipes(user)
  }

  it('summarizes the list instead of showing the full panel', async () => {
    const user = userEvent.setup()
    await openResults(user)

    expect(screen.getByText('2 ingredients')).toBeVisible()
    expect(screen.getByText('egg, milk')).toBeVisible()
    expect(pillNames()).toEqual([])
  })

  it('edits the list in a drawer and updates the summary', async () => {
    const user = userEvent.setup()
    await openResults(user)

    await user.click(screen.getByRole('button', { name: 'Edit' }))
    const drawer = await screen.findByRole('dialog', { name: 'Edit ingredients' })
    expect(within(drawer).getByRole('switch', { name: /I have the pantry basics/ })).toBeChecked()
    await user.click(within(drawer).getByRole('button', { name: 'Remove milk' }))
    await user.click(within(drawer).getByRole('button', { name: 'Done' }))

    await waitFor(() => expect(screen.queryByRole('dialog')).not.toBeInTheDocument())
    expect(screen.getByText('1 ingredient')).toBeVisible()
    expect(screen.getByText('egg')).toBeVisible()
  })
})
