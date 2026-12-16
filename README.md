# pennylane-interview

"It's dinner time!": find the recipes you can cook tonight with the ingredients you have at home.

- `backend/`: Ruby on Rails 8 API with PostgreSQL
- `frontend/`: Vite, React, TypeScript and Mantine
- `openspec/`: specifications and design of the change in progress (`openspec/changes/add-recipe-finder-mvp/`)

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

The coverage was estimated during curation with a one-off approximation of the linking: about 98% of lines would be linked to an ingredient. The definitive figure will come from the coverage report of the recipe import. Whether each merge is right ("cooking spray" → "vegetable oil", "red pepper" → "bell pepper") is a judgment call that no test checks.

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
npm run lint
```

```bash
npm run build
```
