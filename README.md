# pennylane-interview

"It's dinner time!": find the recipes you can cook tonight with the ingredients you have at home.

- `backend/`: Ruby on Rails 8 API with PostgreSQL
- `frontend/`: Vite, React, TypeScript and Mantine
- `openspec/`: specifications and design of the change in progress (`openspec/changes/add-recipe-finder-mvp/`)

## Dataset

The recipes come from `backend/db/data/recipes-en.json.gz`, versioned in the repository: 10,013 recipes scraped from allrecipes.com, provided with the assignment ([original download](https://pennylane-interviewing-assets-20220328.s3.eu-west-1.amazonaws.com/recipes-en.json.gz)).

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
bin/rails server
```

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
