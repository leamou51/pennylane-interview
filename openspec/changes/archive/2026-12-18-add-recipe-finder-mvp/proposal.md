# Proposal

## Why

"It's dinner time!": a user wants to know which recipes they can cook tonight with what they have at home, without shopping or with as little shopping as possible. The provided dataset (10,013 allrecipes recipes) describes ingredients as free text (`"1 (.25 ounce) package active dry yeast"`), so they cannot be reliably compared with the ingredients entered by the user unless they are normalized first.

## What Changes

- Build a web application: Ruby on Rails API back end + PostgreSQL, React + Mantine front end, in a monorepo (`backend/`, `frontend/`).
- Build a versioned **canonical ingredient vocabulary** (~500 entries, with aliases and a "pantry basic" flag), bootstrapped by a candidate extraction script and then reviewed by hand.
- **Import** the dataset: each raw ingredient line is linked to (at most) one canonical ingredient; a coverage report is produced.
- **Ingredient search** for autocomplete, tolerant to typos (PostgreSQL trigrams).
- **Recipe suggestions** ranked by number of missing ingredients (0, 1, 2) then by rating, treating pantry basics as available (can be turned off).
- **Recipe details** showing, for each ingredient line, whether it is available, missing, a pantry basic or unrecognized.
- README: 2 to 3 user stories, technical choices, accepted limitations, use of AI tools.
- Online deployment, done as the last step.

Out of MVP scope (bonus if time allows): total time filter, sort selection, "Got yeast? +N recipes" suggestion, per-section pagination of the results (each section with its own "Show more", to reach recipes missing one ingredient without scrolling past every ready one), filter loosening suggestions, local persistence of ingredients, normalized recipe category (breakfast, starter, main, side, dessert, bread, other) with a category filter (see design D10). Excluded: user accounts, ingredient hierarchy, quantities.

## Capabilities

### New Capabilities
- `ingredient-catalog`: canonical ingredient vocabulary (name, aliases, pantry basic) and ingredient search by name or alias, exact and approximate.
- `recipe-catalog`: idempotent import of the dataset's recipes and linking of each raw ingredient line to a canonical ingredient, with a coverage report.
- `ingredient-selection`: how the user builds their ingredient list (autocomplete, quick add, removal, pantry basics).
- `recipe-suggestions`: computing the recipes the user can make from their ingredients, ranked by missing ingredients then rating, with pagination and counts per number of missing ingredients.
- `recipe-details`: viewing a recipe with the status of each of its ingredients relative to the user's ingredients.

### Modified Capabilities
<!-- None: the project has no specs yet. -->

## Impact

- New code: `backend/` (Rails 8 in API mode), `frontend/` (Vite, React, TypeScript, Mantine).
- Database: PostgreSQL with the `pg_trgm` extension.
- Data: `recipes-en.json.gz` (~1 MB) and `ingredients.yml` versioned in the repository.
- Public API: `GET /api/ingredients`, `GET /api/recipes`, `GET /api/recipes/:id`.
- Deployment: Heroku (Basic dyno, Heroku Postgres Essential-0), from a multi-stage Docker image; configuration through environment variables.
