import { fireEvent, screen, waitFor, within } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import { beforeEach, describe, expect, it, vi } from 'vitest'
import type { RecipeCard } from './api.ts'
import { formatDuration, formatRating } from './format.ts'
import { ResultsScreen } from './ResultsScreen.tsx'
import { renderWithProviders } from './test/render.tsx'

function recipe(id: number, overrides: Partial<RecipeCard> = {}): RecipeCard {
  return {
    id,
    title: `Recipe ${id}`,
    image_url: `https://images.test/${id}.jpg`,
    rating: 4.5,
    total_time: 30,
    raw_category: 'Breakfast Eggs',
    missing_count: 0,
    missing: [],
    other_count: 0,
    ...overrides,
  }
}

const READY = Array.from({ length: 9 }, (_, index) => recipe(index + 1))
const MISSING_ONE = Array.from({ length: 167 }, (_, index) =>
  recipe(100 + index, { missing_count: 1, missing: ['cottage cheese'] }),
)
const RANKED = [...READY, ...MISSING_ONE]

function jsonResponse(body: unknown) {
  return new Response(JSON.stringify(body), { headers: { 'Content-Type': 'application/json' } })
}

function mockRecipes(ranked: RecipeCard[]) {
  return vi.spyOn(globalThis, 'fetch').mockImplementation(async (input) => {
    const url = new URL(String(input), 'http://localhost')
    const page = Number(url.searchParams.get('page'))
    const counts = { 0: 0, 1: 0, 2: 0 }
    for (const { missing_count: missingCount } of ranked) counts[missingCount as 0 | 1 | 2] += 1
    return jsonResponse({ recipes: ranked.slice((page - 1) * 20, page * 20), counts, total: ranked.length, page })
  })
}

const EGG = [{ id: 5, name: 'egg' }]

const cardTitles = () => screen.getAllByRole('article').map((card) => card.getAttribute('aria-label'))

describe('Results screen', () => {
  let fetchMock: ReturnType<typeof mockRecipes>

  beforeEach(() => {
    fetchMock = mockRecipes(RANKED)
  })

  it('shows the total and the sections in order with their counts', async () => {
    renderWithProviders(<ResultsScreen ingredients={EGG} pantry />)

    expect(await screen.findByRole('heading', { name: '176 recipes for your ingredients' })).toBeInTheDocument()
    const sections = screen.getAllByRole('region')
    expect(sections.map((section) => within(section).getByRole('heading', { level: 2 }).textContent)).toEqual([
      'Ready to cook',
      'Missing 1 ingredient',
    ])
    expect(within(sections[0]).getByLabelText('9 recipes')).toHaveTextContent('9')
    expect(within(sections[1]).getByLabelText('167 recipes')).toHaveTextContent('167')
    expect(within(sections[0]).getAllByRole('article')).toHaveLength(9)
    expect(within(sections[1]).getAllByRole('article')).toHaveLength(11)
  })

  it('appends the next 20 ranked recipes with Show more, without duplicates', async () => {
    const user = userEvent.setup()
    renderWithProviders(<ResultsScreen ingredients={EGG} pantry />)
    await screen.findByRole('heading', { name: '176 recipes for your ingredients' })

    await user.click(screen.getByRole('button', { name: 'Show more' }))

    await waitFor(() => expect(screen.getAllByRole('article')).toHaveLength(40))
    expect(cardTitles()).toEqual(RANKED.slice(0, 40).map(({ title }) => title))
    expect(fetchMock).toHaveBeenCalledWith('/api/recipes?ingredient_ids%5B%5D=5&pantry=true&page=2', expect.anything())
  })

  it('hides Show more once every recipe is loaded', async () => {
    fetchMock.mockRestore()
    mockRecipes(READY)
    renderWithProviders(<ResultsScreen ingredients={EGG} pantry />)

    await screen.findByRole('heading', { name: '9 recipes for your ingredients' })
    expect(screen.queryByRole('button', { name: 'Show more' })).not.toBeInTheDocument()
  })
})

describe('Recipe card', () => {
  function renderCards(recipes: RecipeCard[]) {
    mockRecipes(recipes)
    renderWithProviders(<ResultsScreen ingredients={EGG} pantry />)
  }

  it('shows the missing ingredient names', async () => {
    renderCards([recipe(1, { title: 'Squash bake', missing_count: 1, missing: ['spaghetti squash'] })])

    const card = await screen.findByRole('article', { name: 'Squash bake' })
    expect(within(card).getByText('Missing: spaghetti squash')).toBeInTheDocument()
    expect(within(card).queryByText('Ready to cook')).not.toBeInTheDocument()
  })

  it('shows ready to cook with the number of unrecognized lines', async () => {
    renderCards([recipe(1, { title: 'Omelet', other_count: 1 }), recipe(2, { title: 'Popovers', other_count: 3 })])

    expect(within(await screen.findByRole('article', { name: 'Omelet' })).getByText('Ready to cook')).toBeInTheDocument()
    expect(within(screen.getByRole('article', { name: 'Omelet' })).getByText('+1 other item')).toBeInTheDocument()
    expect(within(screen.getByRole('article', { name: 'Popovers' })).getByText('+3 other items')).toBeInTheDocument()
  })

  it('shows no unrecognized-lines indication when every line is recognized', async () => {
    renderCards([recipe(1, { title: 'Omelet' })])

    const card = await screen.findByRole('article', { name: 'Omelet' })
    expect(within(card).queryByText(/other item/)).not.toBeInTheDocument()
  })

  it('shows the title, rating, time and category', async () => {
    renderCards([recipe(1, { title: 'Golden Sweet Cornbread', rating: 4.74, total_time: 70, raw_category: 'Cornbread' })])

    const card = await screen.findByRole('article', { name: 'Golden Sweet Cornbread' })
    expect(within(card).getByRole('heading', { name: 'Golden Sweet Cornbread' })).toBeInTheDocument()
    expect(within(card).getByRole('img', { name: 'Rated 4.74 out of 5' })).toBeInTheDocument()
    expect(within(card).getByText('1 h 10')).toBeInTheDocument()
    expect(within(card).getByText('Cornbread')).toBeInTheDocument()
  })

  it('hides an unknown time and a missing category', async () => {
    renderCards([recipe(1, { title: 'Mystery dish', total_time: null, raw_category: null })])

    const card = await screen.findByRole('article', { name: 'Mystery dish' })
    expect(within(card).queryByText(/min|h /)).not.toBeInTheDocument()
    expect(within(card).queryByText('Breakfast Eggs')).not.toBeInTheDocument()
  })

  it('shows a placeholder when the image fails to load or is missing', async () => {
    renderCards([recipe(1, { title: 'Broken image' }), recipe(2, { title: 'No image', image_url: null })])

    const broken = await screen.findByRole('article', { name: 'Broken image' })
    fireEvent.error(broken.querySelector('img') as HTMLImageElement)
    expect(within(broken).getByRole('img', { name: 'No photo available' })).toBeInTheDocument()
    expect(within(screen.getByRole('article', { name: 'No image' })).getByRole('img', { name: 'No photo available' })).toBeInTheDocument()
  })
})

describe('formatting', () => {
  it('formats durations', () => {
    expect([25, 60, 110].map(formatDuration)).toEqual(['25 min', '1 h', '1 h 50'])
  })

  it('formats ratings', () => {
    expect([4.74, 4.6, 5].map(formatRating)).toEqual(['4.74', '4.6', '5.0'])
  })
})

describe('No results', () => {
  it('says that no recipe matches and invites adding ingredients', async () => {
    mockRecipes([])
    renderWithProviders(<ResultsScreen ingredients={EGG} pantry />)

    expect(await screen.findByRole('heading', { name: 'No recipe matches your ingredients yet' })).toBeVisible()
    expect(screen.getByText(/Add a few more ingredients to see suggestions/)).toBeVisible()
    expect(screen.getByRole('heading', { name: '0 recipes for your ingredients' })).toBeVisible()
    expect(screen.queryByRole('region')).not.toBeInTheDocument()
    expect(screen.queryByRole('button', { name: 'Show more' })).not.toBeInTheDocument()
  })

  it('does not show the message while recipes match', async () => {
    mockRecipes(READY)
    renderWithProviders(<ResultsScreen ingredients={EGG} pantry />)

    await screen.findByRole('heading', { name: '9 recipes for your ingredients' })
    expect(screen.queryByText('No recipe matches your ingredients yet')).not.toBeInTheDocument()
  })
})
