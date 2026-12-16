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

    expect(fetchMock).toHaveBeenCalledTimes(1)
    expect(fetchMock).toHaveBeenCalledWith('/api/ingredients?q=tomato', expect.anything())
  })

  it('reuses a search already made instead of requesting it again', async () => {
    const user = userEvent.setup()
    renderWithProviders(<App />)

    await addIngredient(user, 'egg', 'egg')
    await addIngredient(user, 'egg', 'egg')

    expect(fetchMock).toHaveBeenCalledTimes(1)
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
