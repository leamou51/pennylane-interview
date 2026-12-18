# Tasks

## 1. Monorepo setup

- [x] 1.1 Create `backend/` as a Rails 8 API app with PostgreSQL, RSpec (or Minitest) and `DATABASE_URL` configuration; verify that `bin/rails db:create` and the empty test suite pass
- [x] 1.2 Create `frontend/` with Vite, React, TypeScript and Mantine, plus the `/api` proxy to Rails; verify that `npm run dev` shows a Mantine page and that an `/api/health` call from the front end reaches Rails
- [x] 1.3 Version the dataset `backend/db/data/recipes-en.json.gz` and document local setup in the README (prerequisites, start commands); verify that the documented commands work on a fresh clone

## 2. Data model

- [x] 2.1 Write the migrations for `ingredients` (unique name, `pantry`, `pg_trgm` extension, GIN trigram index), `recipes` and `recipe_ingredients` (unique index on `(recipe_id, position)`, index on `ingredient_id`) per design D2; verify `bin/rails db:migrate` and the generated schema
- [x] 2.2 Create the `Ingredient`, `Recipe` and `RecipeIngredient` models with associations and validations; verify with model tests (name uniqueness, lines ordered by `position` starting at 1, a duplicate `(recipe_id, position)` rejected)

## 3. Ingredient vocabulary

- [x] 3.1 Implement heuristic cleaning of raw lines (design D3); verify with unit tests over a table of real examples (yeast, cheddar, tomatoes, chicken breast, red pepper flakes, "dried basil" kept)
- [x] 3.2 Implement the `ingredients:candidates` task that outputs a CSV of cleaned names sorted by frequency with examples; verify that the CSV is generated and that the top 500 cover about 83% of lines (figure in design.md)
- [x] 3.3 Curate `backend/db/data/ingredients.yml` (~500 entries, aliases, pantry basics) following the rules in design D3 and the `ingredient-catalog` spec; verify with a test that the expected basics are flagged and that "basil", "sesame oil" and "bread flour" are not
- [x] 3.4 Document the vocabulary approach in the README (since moved to design D3, the README linking to it) (cleaning, curation, merge rule, AI use and validation); verify that the section describes the commands actually used

## 4. Recipe import

- [x] 4.1 Extract the word normalization (lowercase, punctuation removed, singularization) shared with the 3.1 cleaning into one module used by both, then implement linking a raw line to the longest vocabulary name or alias (design D4); verify with unit tests the `recipe-catalog` spec scenarios (garlic, cream cheese vs cheese, yeast alias, plural tomatoes, unrecognized line, "eggplant" not linked to "egg"), an irregular plural ("2 bay leaves" linked to "bay leaf"), and that the 3.1 cleaning tests still pass
- [x] 4.2 Implement the idempotent `recipes:import` task (vocabulary upsert, recipe and line import, total time); verify with a test that running the import twice creates no duplicates and that "Golden Sweet Cornbread" has a total time of 35 and 8 ordered lines, that a recipe with prep and cook times at 0 has a `NULL` `total_time`, and that an empty dataset category is stored as a `NULL` `raw_category`
- [x] 4.3 Add the coverage report at the end of the import; run the full import, verify that the link rate is printed and, if it is too low, enrich the vocabulary (back to 3.3)

## 5. Ingredient search

- [x] 5.1 Implement `GET /api/ingredients?q=` with `ILIKE`, `word_similarity` (threshold 0.5, from 4 characters) and the ranking from design D6; verify with request tests the `ingredient-catalog` spec scenarios (chee, durian, empty input, tomatoe, chedar, to, onion first, tomato contained first, most used first)
- [x] 5.2 Validate the threshold on the real vocabulary with about twenty common typos and adjust if needed; verify that the 5.1 tests still pass and record the chosen threshold in design.md

## 6. Recipe suggestions

- [x] 6.1 Implement the suggestions query (design D5): missing ingredients, pantry basics, unlinked lines ignored but counted in `other_count`, at least one shared ingredient, at most 2 missing, ranking, pages of 24, counts; verify with tests on a small dataset every scenario of the `recipe-suggestions` spec
- [x] 6.2 Expose `GET /api/recipes` with the names of each recipe's missing ingredients; verify with a request test the response shape (recipes with `other_count`, counts, total, page) and the no-ingredient case

## 7. Recipe details

- [x] 7.1 Implement `GET /api/recipes/:id` with each line's status (have, missing, pantry, other) and the availability summary; verify with request tests the `recipe-details` spec scenarios, including the 404

## 8. Interface: ingredient selection

- [x] 8.1 Build the "My ingredients" panel: API-backed debounced autocomplete, removable pills, "clear all", "no ingredient matches" message; verify with component tests (or manually) the `ingredient-selection` spec scenarios
- [x] 8.2 Add quick add (fixed list) and the pantry basics switch, on by default and not persisted; verify that an added ingredient disappears from quick add and that a reload turns the switch back on
- [x] 8.3 Show the first-visit state (no ingredients); verify that no recipe request is sent while the list is empty

## 9. Interface: suggestions and details

- [x] 9.1 Show suggestions in sections titled by number of missing ingredients with counts, cards (image with placeholder, title, rating, time, raw category when present, "Missing: …" or "ready to cook", "+N other item(s)" when `other_count` > 0) and "Show more"; verify manually with "egg, milk, cheddar cheese, bacon, onion" that order and counts match the API
- [x] 9.2 Show the "no recipe" state; verify with an unlikely ingredient list
- [x] 9.3 Show details in a modal (full screen on mobile) with line statuses and the summary; verify that closing it keeps the list and the scroll position of the results
- [x] 9.4 Check the layout at mobile width (390 px) and on desktop for the three screens

## 10. README and deliverables

- [x] 10.1 Write in the README the 3 user stories, the technical choices and their alternatives (linking to design.md), the accepted limitations (unrecognized lines, one line = one ingredient, letter swaps, aliases only shown as a hint) and the use of AI tools; verify that every design.md decision is summarized there

## 11. Deployment

- [x] 11.1 Choose the hosting provider and the PostgreSQL provider; write the multi-stage Dockerfile (front-end build copied into `backend/public`, fallback route to `index.html`); verify that the image builds and serves the front end and the API locally
- [x] 11.2 Deploy, run the migrations then `recipes:import` on the remote database; verify the full flow on the public URL (adding ingredients, suggestions, details) and add the URL to the README

## 12. Bonus (optional): normalized category

Only if time allows once groups 1 to 11 are done; remove this group before archiving if it is not done.

- [ ] 12.1 Add the nullable `category` column (closed set of values) and write `backend/db/data/categories.yml` (ordered keyword rules and overrides) per design D10; verify with unit tests on real raw categories and titles ("Yeast Bread" → bread, "Egg Salad" → starter, "Everyday Cooking" + "Instant Pot Beef Stew" → main)
- [ ] 12.2 Classify recipes during `recipes:import` (raw category, then title, then `NULL`) and extend the coverage report with the share per source and the top unclassified raw categories; verify by running the full import
- [ ] 12.3 Add an optional `category` filter to `GET /api/recipes` and a category selector in the interface; verify with a request test and manually that "main" excludes muffins and pancakes
- [ ] 12.4 Document the taxonomy and its limitations in the README; verify that the coverage figures in it match the import report

## Workflow follow-up

- Archive the change once the application is delivered and reviewed.
