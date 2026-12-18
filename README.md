# pennylane-interview

"It's dinner time!": find the recipes you can cook tonight with the ingredients you have at home.

**Live demo:** <https://secure-inlet-72745-4f9134c7c775.herokuapp.com/>

- `backend/`: Ruby on Rails 8 API with PostgreSQL
- `frontend/`: Vite, React, TypeScript and Mantine
- `openspec/`: specifications and design of the change in progress (`openspec/changes/add-recipe-finder-mvp/`)

## User stories

1. **As a home cook with a few things in the fridge**, I want to enter my ingredients quickly, with autocomplete that tolerates typos and a few one-click suggestions, so that I can describe what I have in seconds.
2. **As someone who does not want to go shopping tonight**, I want to see the recipes I can cook right now first, then those missing one or two ingredients, each with what is missing, so that I can pick a dish or decide on a single short errand.
3. **As someone about to cook**, I want to open a recipe and see, line by line, what I have, what is missing and what is a pantry basic, so that I can check nothing is missing before I start.

The detailed behavior is in the specs: `openspec/changes/add-recipe-finder-mvp/specs/`.

## Technical choices

Each choice is detailed, with the alternatives considered, in [`design.md`](openspec/changes/add-recipe-finder-mvp/design.md) (decisions D1 to D10).

| | Choice | Main alternative set aside |
|---|---|---|
| **D1. Architecture** | Monorepo: Rails 8 API + React SPA. The front end calls `/api/...` with relative paths (Vite proxy in development, Rails serving the build in production): one URL, no CORS. | Server-rendered Rails views; front end and API deployed separately. |
| **D2. Data model** | `recipes`, `recipe_ingredients` (one row per raw line, with its text, position and linked ingredient, or none) and `ingredients` (name, aliases array, pantry flag). `total_time` is `NULL` when unknown. | Raw lines as an array on `recipes` plus a join table; a line linked to several ingredients. |
| **D3. Vocabulary** | A versioned, hand-reviewed YAML file of 589 ingredients, bootstrapped from the most frequent cleaned lines (see [Ingredient vocabulary](#ingredient-vocabulary)). | `ILIKE` on raw text ("egg" matches "eggplant"); a vocabulary recomputed at each import; LLM extraction; an ingredient hierarchy. |
| **D4. Linking** | At import, each raw line is linked to the longest vocabulary name or alias it contains as whole words, after the same normalization on both sides (lowercase, punctuation, singular). `recipes:import` is explicit and idempotent. | Plain substring matching; import inside `db:seed`. |
| **D5. Suggestions** | One SQL query: candidate recipes sharing a non-basic ingredient with the user, missing ingredients counted and named per recipe, at most 2 missing, ranked by missing count then rating, 24 per page (a multiple of the 1 to 4 card columns) with offset pagination. A second query over the same steps gives the totals per missing count. | A response grouped by missing count with per-group pagination; totals through window functions; cursor pagination (no gain: the sort depends on the user and is recomputed anyway). |
| **D6. Ingredient search** | PostgreSQL `pg_trgm`: `ILIKE` for substrings plus `word_similarity` (threshold 0.5, validated on 30 common typos) from 4 characters, over names and aliases, ranked by match quality then usage in recipes. Raw SQL with named binds. | `ILIKE` alone; `similarity`; Levenshtein distance; a materialized view of search terms (planned evolution if the vocabulary grows). |
| **D7. API** | Three stateless JSON endpoints: `GET /api/ingredients`, `GET /api/recipes`, `GET /api/recipes/:id`. The ingredient list and the pantry switch are sent on every call. Plain serialization in controllers. | A serialization library; server-side sessions. |
| **D8. Front end** | Vite, React, TypeScript and Mantine; two screens (home, results) and a details modal; TanStack Query for requests (cancellation, cache, "Show more"); fixed quick add of six ingredients. | A router with a details page; plain `fetch` in custom hooks; a state management library. |
| **D9. Deployment** | Heroku: an always-on Basic dyno and Heroku Postgres Essential-0, from a multi-stage Docker image that serves the front end and the API on one URL; migrations at release, import run once by hand. | Fly.io + Neon (two accounts, more configuration); Render + Neon (free, but sleeps about a minute); Railway (trial limited to 30 days or 5 $). |
| **D10. Bonus** | Normalized recipe category with a "main dishes" filter, designed but not built. | |

## Accepted limitations

- **Unrecognized lines are ignored.** About 1.7% of lines match no vocabulary entry (brand products, rare ingredients, non-food items such as aluminum foil). They never count as missing, so a recipe can be "ready to cook" while needing one of them. The card shows "+N other item(s)" and the details mark these lines "Not checked". The coverage report of `recipes:import` lists the most frequent ones, to enrich the vocabulary.
- **One line = one ingredient.** A line such as "salt and pepper" or "butter or margarine" is linked to a single ingredient. These lines are mostly pantry basics or alternatives, so the missing counts are barely affected.
- **Substitutable ingredients are merged.** Spaghetti and penne are both "pasta", chicken stock is "chicken broth": the app answers "what can I cook", not "do I have the exact product". There is no hierarchy either: "cheese" does not stand for "parmesan cheese". Quantities are ignored.
- **Letter swaps are poorly tolerated.** Trigram similarity finds "mozarela" or "chedar", but not "onoin" or "avacado". The intended ingredient is not always first: "tomatoe" gives "tomato" in third position.
- **Aliases are searched, but only shown as a hint.** Typing "spaghetti" suggests "pasta (spaghetti)" and adds "pasta": the user cannot pick a specific pasta shape.
- **Nothing is saved.** The ingredient list and the pantry switch are lost on reload (local persistence is a bonus left out of the MVP).
- **External images.** Recipe photos are links to the original site and may not load; a placeholder is shown.
- **The trigram index is not used yet.** At about 600 ingredients, PostgreSQL scans the table; a search takes about 3 ms in the database, which is accepted for the MVP (design D6).

## Use of AI tools

The project was built with an AI coding assistant (Claude Code), with the author reviewing and steering each step:

- **Specification:** the OpenSpec proposal, design and specs were drafted with the assistant from the assignment and the dataset analysis, then reviewed and amended by hand; every later product decision (two screens, quick add list, alias search, wording) was taken by the author and written back into the design.
- **Code:** implemented task by task from `tasks.md`, one pull request per task. Each change was reviewed by the author, who questioned the code line by line and asked for changes (factory methods, raw SQL with named binds, query objects, naming, removed comments…).
- **Vocabulary:** drafted with the assistant from the candidate list, then corrected (see [Use of AI](#3-use-of-ai) below).
- **Verification:** the assistant ran the test suites, measured queries on the full import and drove the interface in a headless browser at several screen sizes to check the layout.

## Dataset

The recipes come from `backend/db/data/recipes-en.json.gz`, versioned in the repository: 10,013 recipes scraped from allrecipes.com, provided with the assignment ([original download](https://pennylane-interviewing-assets-20220328.s3.eu-west-1.amazonaws.com/recipes-en.json.gz)).

## Ingredient vocabulary

Recipe ingredients are free text (`"1 (.25 ounce) package active dry yeast"`), so they cannot be compared with the ingredients a user enters. Both sides are therefore tied to a canonical vocabulary, `backend/db/data/ingredients.yml`: 589 ingredients, each with a name, optional aliases and a "pantry basic" flag. This file is the source of truth and is edited by hand. See design D3 and D4 in `openspec/changes/add-recipe-finder-mvp/design.md`.

```yaml
- name: green onion
  aliases: [scallion, spring onion]
- name: dried basil
  pantry: true
  aliases: [dried basil leaves]
- name: basil
  aliases: [fresh basil, basil leaves]
```

### 1. Cleaning the raw lines

`IngredientLineCleaner` (`backend/app/services/ingredient_line_cleaner.rb`) turns a raw line into a candidate name: lowercase, accents and ®/™ removed, parentheses removed, first comma-separated segment that still has a name, leading quantities and units removed, cut at "or" / "for", descriptors ("chopped", "skinless"…) and filler words ("to taste"…) removed, words singularized. "dried", "fresh" and "ground" are kept, since they separate a dried spice from a fresh herb.

The candidates are listed by frequency with, from `backend/`:

```bash
bin/rails ingredients:candidates
```

It writes `backend/tmp/ingredient_candidates.csv` (or the path given in `OUTPUT`), with each name, its number of lines, its cumulative share and three example lines. On the dataset: 96,417 lines give 6,879 distinct names; the 500 most frequent cover 82.8% of lines, the 1,000 most frequent 89.2%.

### 2. Curation

The vocabulary was built from the first ~900 names of that CSV, with these rules:

- **One entry per ingredient a home cook would swap without thinking.** Variants become aliases: scallion → green onion, chicken stock → chicken broth, margarine → butter, red and green pepper → bell pepper, and the interchangeable pasta shapes (spaghetti, penne, macaroni, fettuccine…) → pasta. Lasagna noodles, egg noodles, orzo and Asian noodles stay separate.
- **Aliases only where the words differ.** Linking (design D4) keeps the longest name or alias contained in the raw line, so "1 cup shredded sharp Cheddar cheese" already matches "cheddar cheese". Aliases are for variants such as "parmigiano reggiano" → "parmesan cheese".
- **Different ingredients sharing a word stay separate**: "cream cheese" and "cheese", "onion powder" and "onion", "rice vinegar" and "rice", "lemon extract" and "lemon".
- **A plain herb is the fresh herb**: "thyme" is fresh, "dried thyme" is a pantry basic.
- **Pantry basics** (80 entries), as listed in the `ingredient-catalog` spec: salt, black pepper, dried spices and herbs, olive oil, vegetable oil, canola oil, butter, all-purpose flour, white sugar, brown sugar and water. Generic aliases ("pepper", "flour", "oil", "sugar") point to them.
- **Ties are resolved with longer aliases**: "cherry tomatoes" would otherwise match "cherry" and "tomato" equally, so it is an alias of "tomato".
- **Non-food items are left out** (toothpicks, aluminum foil, skewers): they stay unrecognized and never count as missing ingredients.

### 3. Use of AI

The curation was drafted with an AI assistant (Claude Code): it read the candidate CSV, proposed the entries, aliases and pantry flags, and generated the sorted YAML with a one-off script that is not versioned. Most aliases come from the candidate list. 25 aliases match no line of the dataset: they are mostly British spellings and synonyms from the assistant's general knowledge, such as "courgette" or "aubergine".

### 4. Validation

From `backend/`:

```bash
bundle exec rspec spec/data/ingredients_yml_spec.rb
```

These tests check that names are unique and lowercase, that no name or alias belongs to two entries once singular and plural forms are ignored, and that the pantry basics of the spec are flagged while "basil", "sesame oil", "bread flour" and "confectioners sugar" are not.

The coverage was estimated during curation with a one-off approximation of the linking: about 98% of lines would be linked to an ingredient. The coverage report of the recipe import confirms it: 98.3% of lines are linked. Whether each merge is right ("cooking spray" → "vegetable oil", "red pepper" → "bell pepper") is a judgment call that no test checks.

## Local setup

### Prerequisites

- Ruby 3.3.6 (see `backend/.ruby-version`) and Bundler
- Node.js 20.19+ or 22.12+, and npm
- PostgreSQL 14 or later, running locally (tested with 16), with the `pg_trgm` extension available (shipped with PostgreSQL in the `postgresql-contrib` package on most systems)

### Database connection

By default, the back end connects to the local PostgreSQL server through its socket, as the current system user, which needs the right to create databases. To use another server or user, set `DATABASE_URL`:

```bash
export DATABASE_URL=postgres://user:password@localhost:5432/recipe_finder_development
```

The test suite uses the same server but always runs on its own database, `recipe_finder_test`.

### Back end

```bash
cd backend
```

```bash
bundle install
```

```bash
bin/rails db:prepare
```

```bash
bin/rails recipes:import
```

```bash
bin/rails server
```

`recipes:import` loads the vocabulary from `db/data/ingredients.yml`, then imports the 10,013 recipes of the dataset and links each ingredient line to the vocabulary (about 10 s). It ends with a coverage report: the share of linked lines (98.3% with the current vocabulary) and the 50 most frequent unlinked lines, which show what to add to the vocabulary. It can be run again at any time, for example after editing the vocabulary: it replaces the recipes and lines without creating duplicates, and keeps the same recipe ids.

The API listens on <http://localhost:3000>; <http://localhost:3000/api/health> returns `{"status":"ok"}`.

### Front end

In another terminal:

```bash
cd frontend
```

```bash
npm install
```

```bash
npm run dev
```

The application is served on <http://localhost:5173>. Vite forwards `/api` calls to Rails on port 3000 (set `API_URL` to use another address).

### Docker image

The `Dockerfile` at the repository root builds the whole application: the front end is built, then served by Rails with the API, on a single port. From the repository root:

```bash
docker build -t recipe-finder .
```

```bash
docker run --rm -p 3000:3000 -e DATABASE_URL=postgres://user:password@host:5432/recipe_finder -e SECRET_KEY_BASE=$(openssl rand -hex 64) recipe-finder
```

The database must already be migrated and imported: run `bin/rails db:migrate` then `bin/rails recipes:import` in the image, with the same variables. The application is then served on <http://localhost:3000>.

## Deployment

The application is deployed on Heroku (design D9) from the same image, through `heroku.yml`, which runs the migrations at each release. First deployment, with the Heroku CLI, from the repository root:

```bash
heroku create
```

```bash
heroku stack:set container
```

```bash
heroku addons:create heroku-postgresql:essential-0
```

```bash
heroku config:set SECRET_KEY_BASE=$(openssl rand -hex 64)
```

```bash
git push heroku main
```

```bash
heroku run bin/rails recipes:import
```

The import is only needed once, and again after a change to the vocabulary.

### Tests and checks

From `backend/`:

```bash
bundle exec rspec
```

```bash
bin/rubocop
```

From `frontend/`:

```bash
npm test
```

```bash
npm run lint
```

```bash
npm run build
```
