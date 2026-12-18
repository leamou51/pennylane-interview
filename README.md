# pennylane-interview

"It's dinner time!": find the recipes you can cook tonight with the ingredients you have at home.

**Live demo:** <https://secure-inlet-72745-4f9134c7c775.herokuapp.com/>

## Where to find what

- `backend/`: Ruby on Rails 8 API with PostgreSQL.
- `frontend/`: Vite, React, TypeScript and Mantine.
- `openspec/`: the specification and design of the project, written with [OpenSpec](https://github.com/Fission-AI/OpenSpec) before the code and kept up to date with it:
  - `specs/`: the expected behavior of each capability, requirement by requirement, with scenarios;
  - `changes/archive/2026-12-18-add-recipe-finder-mvp/`: the change that built the MVP, with `proposal.md` (why, and what is in and out of scope), `design.md` (the technical decisions D1 to D10, each with the alternatives considered and the measurements behind it) and `tasks.md` (the implementation steps, one pull request each).

## User stories

1. **As a home cook with a few things in the fridge**, I want to enter my ingredients quickly, with autocomplete that tolerates typos and a few one-click suggestions, so that I can describe what I have in seconds.
2. **As someone who does not want to go shopping tonight**, I want to see the recipes I can cook right now first, then those missing one or two ingredients, each with what is missing, so that I can pick a dish or decide on a single short errand.
3. **As someone about to cook**, I want to open a recipe and see, line by line, what I have, what is missing and what is a pantry basic, so that I can check nothing is missing before I start.

## Main technical choices

The reasons and the alternatives are in [`design.md`](openspec/changes/archive/2026-12-18-add-recipe-finder-mvp/design.md).

- **A canonical ingredient vocabulary** (D3): recipe ingredients are free text, so 589 ingredients, with aliases and a "pantry basic" flag, are curated in a versioned YAML file, `backend/db/data/ingredients.yml`.
- **Lines linked at import** (D4): each raw line is linked to the longest vocabulary term it contains; 98.3% of lines are linked.
- **Suggestions in one SQL query** (D5): missing ingredients counted per recipe, at most 2, ranked by missing count then rating.
- **Typo-tolerant search with `pg_trgm`** (D6), over names and aliases.
- **A stateless API and a React front end** (D7, D8): the ingredient list is sent on every call; TanStack Query handles requests and pagination.
- **One Docker image on Heroku** (D1, D9): Rails serves the front end and the API on a single URL.

## Accepted limitations

- **Unrecognized lines are ignored** (1.7% of lines: brands, rare ingredients, non-food items): they never count as missing; cards show "+N other item(s)" and details mark them "Not checked".
- **One line = one ingredient**: "salt and pepper" is linked to salt only.
- **Substitutable ingredients are merged** (spaghetti and penne are "pasta"), with no hierarchy ("cheese" does not stand for "parmesan cheese") and no quantities.
- **Letter swaps are poorly tolerated**: "mozarela" is found, "onoin" is not.
- **Aliases are only a hint**: "spaghetti" suggests and adds "pasta".
- **Nothing is saved**: the ingredient list is lost on reload.
- **Recipe photos** are external links that may not load; a placeholder is shown.

## Use of AI tools

The project was built with an AI coding assistant (Claude Code), with the author reviewing and steering each step:

- **Specification:** the OpenSpec artifacts were drafted with the assistant from the assignment and an analysis of the dataset, then reviewed and amended; every later product decision (two screens, quick add list, alias search, wording) was taken by the author and written back into the design.
- **Code:** implemented task by task from `tasks.md`, one pull request per task, each reviewed by the author, who questioned the code and asked for changes.
- **Vocabulary:** drafted by the assistant from the most frequent cleaned lines, then corrected (design D3).
- **Verification:** the assistant ran the test suites, measured queries on the full import and drove the interface in a headless browser at several screen sizes.

## Dataset

`backend/db/data/recipes-en.json.gz`: 10,013 recipes scraped from allrecipes.com, provided with the assignment ([original download](https://pennylane-interviewing-assets-20220328.s3.eu-west-1.amazonaws.com/recipes-en.json.gz)).

## Running locally

Prerequisites: Ruby 3.3.6 and Bundler, Node.js 20.19+ or 22.12+, PostgreSQL 14+ with the `pg_trgm` extension (in the `postgresql-contrib` package on most systems). The back end connects to the local server as the current user; set `DATABASE_URL` to use another server or user.

Back end, on <http://localhost:3000>:

```bash
cd backend
bundle install
bin/rails db:prepare
bin/rails recipes:import
bin/rails server
```

`recipes:import` loads the vocabulary and the recipes (about 15 s) and ends with a coverage report. It can be run again at any time, for example after editing the vocabulary.

Front end, on <http://localhost:5173>, in another terminal (Vite forwards `/api` to Rails):

```bash
cd frontend
npm install
npm run dev
```

Tests and checks:

```bash
(cd backend && bundle exec rspec && bin/rubocop)
(cd frontend && npm test && npm run lint && npm run build)
```

## Docker and deployment

The `Dockerfile` at the repository root builds the whole application, served by Rails on one port:

```bash
docker build -t recipe-finder .
docker run --rm -p 3000:3000 -e DATABASE_URL=postgres://user:password@host:5432/recipe_finder -e SECRET_KEY_BASE=$(openssl rand -hex 64) recipe-finder
```

The live demo runs this image on Heroku (design D9) through `heroku.yml`, which runs the migrations at each release. First deployment, from the repository root:

```bash
heroku create
heroku stack:set container
heroku addons:create heroku-postgresql:essential-0
heroku config:set SECRET_KEY_BASE=$(openssl rand -hex 64)
git push heroku main
heroku ps:type web=basic
heroku run bin/rails recipes:import
```
