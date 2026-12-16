import { screen, waitFor, within } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import { beforeEach, describe, expect, it, vi } from 'vitest'
import App from './App.tsx'
import { renderWithProviders } from './test/render.tsx'

const VOCABULARY = [
  { id: 1, name: 'tomato' },
  { id: 2, name: 'tomato sauce' },
  { id: 3, name: 'potato' },
  { id: 4, name: 'bacon' },
  { id: 5, name: 'egg' },
  { id: 6, name: 'eggplant' },
  { id: 7, name: 'chicken' },
  { id: 8, name: 'chicken breast' },
  { id: 9, name: 'rice' },
  { id: 10, name: 'pasta' },
  { id: 11, name: 'onion' },
  { id: 12, name: 'garlic' },
  { id: 13, name: 'cheddar cheese' },
  { id: 14, name: 'yeast' },
  { id: 15, name: 'milk' },
]

function mockIngredientSearch() {
  return vi.spyOn(globalThis, 'fetch').mockImplementation(async (input) => {
    const query = new URL(String(input), 'http://localhost').searchParams.get('q') ?? ''
    const results = VOCABULARY.filter((ingredient) => ingredient.name.includes(query.toLowerCase()))
    return new Response(JSON.stringify(results), { headers: { 'Content-Type': 'application/json' } })
  })
}

const input = () => screen.getByLabelText('My ingredients')
const pillNames = () =>
  screen.queryAllByRole('button', { name: /^Remove / }).map((button) => button.getAttribute('aria-label')?.replace('Remove ', ''))

const searchCalls = (fetchMock: ReturnType<typeof mockIngredientSearch>, query: string) =>
  fetchMock.mock.calls.filter(([url]) => url === `/api/ingredients?q=${encodeURIComponent(query)}`)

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
