# Design

## Context

Empty repository (README and OpenSpec configuration only). See `proposal.md` for motivation and scope, and the specs for expected behavior.

Findings on the dataset (`recipes-en.json`, 10,013 recipes) that shape the design:

- Fields: `title`, `prep_time`, `cook_time`, `ingredients` (free-text lines), `ratings`, `category`, `author`, `image`. `cuisine` is always empty (ignored). 303 recipes have both `prep_time` and `cook_time` at 0 (time unknown); `cook_time` alone is 0 for 1,566 recipes (often no-cook dishes, a genuine zero).
- `category` has 983 distinct values (248 used once, 65 recipes without one) of mixed nature: dish type ("Muffins"), cuisine ("Mexican Recipes"), main ingredient ("Chicken Breasts") or catch-all ("Everyday Cooking", 373 recipes).
- 96,417 ingredient lines, 33,230 distinct. After heuristic cleaning (quantities, units, parentheses, descriptors), 6,879 distinct names remain; the 500 most frequent cover 82.8% of lines, the 1,000 most frequent 89.2% (measured with `ingredients:candidates`).
- Images are external URLs (meredithcorp) whose availability is not guaranteed.

Assignment constraints: Rails + PostgreSQL required, well-thought UX, no excessive styling effort, no over-engineering, no feature outside the problem statement.

## Goals / Non-Goals

**Goals:**
- Make the user's ingredients comparable with recipe ingredients through a canonical vocabulary.
- Compute suggestions in a single SQL query, with no cache or external search engine.
- A stateless API: the front end sends the ingredient list and the pantry basics switch state on every call.
- Choices that are simple to explain in the debrief.

**Non-Goals:**
- User accounts and server-side persistence.
- Ingredient hierarchy (a generic "cheese" satisfied by "parmesan").
- Quantities.
- Linking one line to several ingredients.
- Performance tuning beyond basic indexing (10,000 recipes).

## Decisions

### D1. Architecture: monorepo, Rails API + React SPA

```
pennylane-interview/
  backend/    Rails 8 --api, PostgreSQL
  frontend/   Vite + React + TypeScript + Mantine
```

The front end calls the API with relative paths (`/api/...`). In development, Vite proxies `/api` to Rails. In production, Rails also serves the front-end build (`public/`) with a fallback route to `index.html`: a single URL, no CORS. Configuration goes through environment variables (`DATABASE_URL`).

*Alternatives:* server-rendered Rails views (simpler, but a React + Mantine SPA was chosen for the autocomplete and list UX); front end and API deployed separately (CORS and two deployments to manage, with no benefit here). Relative calls keep both options open until deployment.

### D2. Data model

```
recipes                    recipe_ingredients                ingredients
-------                    ------------------                -----------
id                         id                                id
title                      recipe_id      FK                 name    UNIQUE (btree)
prep_time    int (min)     position       int (from 1)               GIN (name gin_trgm_ops)
cook_time    int (min)     raw_text       text               pantry  bool
total_time   int NULL      ingredient_id  FK NULL, index
                           UNIQUE (recipe_id, position)
rating       decimal
raw_category
author
image_url
```

- `recipe_ingredients` holds one row per raw line: it serves both the details view (`raw_text` ordered by `position`) and the computation (`ingredient_id`).
  - `raw_text` is the line exactly as in the dataset. It keeps quantities and details (there is no quantity column), keeps unlinked lines displayable as "other", and allows linking to be recomputed from the database after a vocabulary change, without rereading the dataset.
  - `position` is the line's rank in the dataset's `ingredients` array, starting at 1. A table has no intrinsic order, so it is required to display lines in their original order.
  - The unique index on `(recipe_id, position)` guarantees a recipe never has two lines at the same rank (a safeguard for the idempotent import) and serves `ORDER BY position` in the details view. It replaces a plain index on `recipe_id`, of which it is a prefix.
- `raw_category` stores the dataset category as provided (empty → `NULL`). It is only displayed. The name leaves room for a normalized `category` taken from a closed set of values (bonus, D10), with `raw_category` remaining the untouched source.
- `total_time` is stored (computed at import) to simplify a future time filter or sort. It is `NULL` when `prep_time` and `cook_time` are both 0, otherwise their sum. `prep_time` and `cook_time` keep the dataset values, since a single 0 can be genuine (no-cook recipe). `NULL` rather than 0 for "unknown": Postgres sorts `NULL` last in ascending order and `total_time <= 15` excludes it, so a time sort or filter needs no special case, whereas 0 would put unknown recipes first and inside every time filter.
- No popularity column on `ingredients` (such as `recipes_count`): it would denormalize data that must be maintained whenever recipes are added or removed, and would make ingredients depend on recipes. Autocomplete ranking relies on text relevance (D6) and quick add on a fixed front-end list.
- Aliases are stored in an `aliases` string array on `ingredients`, loaded at import: the autocomplete searches them (D6). An array rather than a separate table: aliases are only read with their ingredient, and the search unnests them on about 600 rows.

*Alternatives:* raw lines as `text[]` on `recipes` plus a separate join table (two sources for the same information); a many-to-many line-to-ingredients join table (handles "salt and pepper", but such lines are almost always basics or "A or B" alternatives; the added complexity is not justified).

### D3. Canonical vocabulary: versioned YAML file

`backend/db/data/ingredients.yml`: 589 ingredients, each with a name, optional aliases and a "pantry basic" flag. It is edited by hand and is the source of truth.

```yaml
- name: green onion
  aliases: [scallion, spring onion]
- name: dried basil
  pantry: true
  aliases: [dried basil leaves]
- name: basil
  aliases: [fresh basil, basil leaves]
```

**Bootstrapping.** `bin/rails ingredients:candidates` (`IngredientLineCleaner`) turns each raw line into a candidate name: lowercase, accents and ®/™ removed, parentheses removed, first comma-separated segment that still has a name, leading quantities and units removed, cut at "or" / "for", descriptors ("chopped", "skinless"…) and filler words ("to taste"…) removed, words singularized. "dried", "fresh" and "ground" are kept, since they separate a dried spice from a fresh herb. It writes `backend/tmp/ingredient_candidates.csv` (or the path in `OUTPUT`): each name, its number of lines, its cumulative share and three example lines. On the dataset, 96,417 lines give 6,879 distinct names; the 500 most frequent cover 82.8% of lines, the 1,000 most frequent 89.2%. The vocabulary was built from the first ~900 names, with help from an AI tool, then versioned.

Curation rules ("flat, merged" model):
- **One entry per ingredient a home cook would swap without thinking.** Variants become aliases: scallion → green onion, chicken stock → chicken broth, margarine → butter, red and green pepper → bell pepper, and the interchangeable pasta shapes (spaghetti, penne, macaroni, fettuccine…) → pasta. Lasagna noodles, egg noodles, orzo and Asian noodles stay separate.
- **Aliases only where the words differ.** Linking (D4) keeps the longest name or alias contained in the raw line, so "1 cup shredded sharp Cheddar cheese" already matches "cheddar cheese". Aliases are for variants such as "parmigiano reggiano" → "parmesan cheese".
- **Different ingredients sharing a word stay separate**: "cream cheese" and "cheese", "onion powder" and "onion", "rice vinegar" and "rice", "lemon extract" and "lemon".
- **A plain herb is the fresh herb**: "thyme" is fresh, "dried thyme" is a pantry basic.
- **Pantry basics** (80 entries), as listed in the `ingredient-catalog` spec: salt, black pepper, dried spices and herbs, olive, vegetable and canola oil, butter, all-purpose flour, white and brown sugar, water. Generic aliases ("pepper", "flour", "oil", "sugar") point to them.
- **Ties are resolved with longer aliases**: "cherry tomatoes" would otherwise match "cherry" and "tomato" equally, so it is an alias of "tomato".
- **Non-food items are left out** (toothpicks, aluminum foil, skewers): they stay unrecognized and never count as missing ingredients.

**Use of AI.** The assistant read the candidate CSV, proposed the entries, aliases and pantry flags, and generated the sorted YAML with a one-off script that is not versioned. Most aliases come from the candidate list; 25 match no line of the dataset, mostly British spellings and synonyms from the assistant's general knowledge ("courgette", "aubergine"). They are kept on purpose: they cost nothing and help a user who types them.

**Validation.** `spec/data/ingredients_yml_spec.rb` checks that names are unique and lowercase, that no name or alias belongs to two entries once singular and plural are ignored, and that the pantry basics of the spec are flagged while "basil", "sesame oil", "bread flour" and "confectioners sugar" are not. The import's coverage report measures the result: 98.3% of lines are linked. Whether each merge is right ("cooking spray" → "vegetable oil", "red pepper" → "bell pepper") is a judgment call that no test checks.

*Alternatives:* `ILIKE` on raw text at query time ("egg" matches "eggplant", no missing-ingredient computation or clean autocomplete); vocabulary recomputed on every import (unstable, not reviewable); LLM extraction (opaque, still requires review); hierarchy with `parent_id` (asymmetric rule and more complex SQL for little gain).

### D4. Linking lines: longest term on the raw line

At import, each raw line is normalized (lowercase, punctuation removed, words singularized) and compared with the set of normalized vocabulary names and aliases; the longest term present as a sequence of whole words wins; on equal length, the leftmost term in the line wins ("salt and pepper to taste" links to "salt"). Matching runs on the raw line, not on the cleaned version from D3: the vocabulary acts as the filter, which is more robust than piling up regular expressions.

The raw line and the vocabulary names and aliases go through the same word normalization as the D3 cleaning (lowercase, punctuation removed, and the same singularization, including its corrections for words the Rails inflector gets wrong such as "leaves", "olives" and "cloves"), shared in a single module. Vocabulary names come from the cleaned candidates, so they are written in the singular the cleaning produces: with another rule, "2 bay leaves" would become "bay leafe" and miss "bay leaf".

The import is an explicit, idempotent task (`recipes:import`): vocabulary loaded by upsert on `name`, then recipes and lines recreated in a transaction. It prints the coverage report (`recipe-catalog` spec).

*Alternatives:* plain substring matching ("egg" would match "eggplant"); import inside `db:seed` (mixes demo data and import; a dedicated task is more explicit).

### D5. Suggestions computed in one query

```sql
WITH candidates AS (   -- recipes sharing at least one non-basic ingredient with the user
  SELECT ri.recipe_id
  FROM recipe_ingredients ri
  JOIN ingredients i ON i.id = ri.ingredient_id
  WHERE ri.ingredient_id IN (:have) AND NOT i.pantry
),
scored AS (
  SELECT ri.recipe_id AS id,
         COUNT(DISTINCT ri.ingredient_id) FILTER (
           WHERE ri.ingredient_id IS NOT NULL
             AND ri.ingredient_id NOT IN (:have)
             AND NOT (i.pantry AND :pantry_on)
         ) AS missing_count,
         COALESCE(
           array_agg(DISTINCT i.name ORDER BY i.name) FILTER (
             WHERE ri.ingredient_id IS NOT NULL
               AND ri.ingredient_id NOT IN (:have)
               AND NOT (i.pantry AND :pantry_on)
           ),
           CAST('{}' AS varchar[])
         ) AS missing_names,
         COUNT(*) FILTER (WHERE ri.ingredient_id IS NULL) AS other_count
  FROM recipe_ingredients ri
  LEFT JOIN ingredients i ON i.id = ri.ingredient_id   -- unlinked lines kept, for other_count
  WHERE ri.recipe_id IN (SELECT recipe_id FROM candidates)
  GROUP BY ri.recipe_id
)
SELECT r.*, s.missing_count, s.missing_names, s.other_count
FROM scored s
JOIN recipes r ON r.id = s.id
WHERE s.missing_count <= 2
ORDER BY s.missing_count, r.rating DESC, r.id
LIMIT 24 OFFSET :offset;
```

- `candidates` restricts the computation to recipes sharing at least one non-basic ingredient with the user (served by the index on `ingredient_id`), instead of scoring all 10,000 recipes. It also implements the "at least one shared non-basic ingredient" rule, so no separate shared counter is needed.
- `scored` works on `recipe_ingredients` alone; `recipes` is joined only at the end, for the displayed columns.
- Unlinked lines (`ingredient_id IS NULL`) never count as missing (`IS NOT NULL` in the filter): counting them would leave most recipes never "ready to cook" whatever the user has (an estimate with a 500-entry vocabulary gives ~75% of recipes with at least one unlinked line, ~20% with three or more). They are counted separately in `other_count`, which the card shows ("+1 other item") so the compromise stays visible; the left join keeps them for that count.
- `COUNT(DISTINCT …)` counts an ingredient appearing on several lines once.
- `array_agg(DISTINCT i.name ORDER BY i.name)` collects the names of the missing ingredients in the same pass, with the same filter as `missing_count`: an ingredient on several lines appears once, and names are sorted alphabetically so the same request always returns the same list. `COALESCE` turns the `NULL` of a ready recipe into an empty array. `CAST(… AS …)` is used instead of `::`, which Rails named binds would read as a parameter.
- `r.id` as the last sort key makes pagination deterministic.

**Parameters.** `:have`, `:pantry_on` and `:offset` are named bind parameters filled by the back end from the HTTP request, never interpolated: `:have` from `ingredient_ids[]` (cast to integers, duplicates removed), `:pantry_on` from `pantry` (boolean, default `true`), `:offset` from `page` (`(page - 1) * 24`, page defaulting to 1). The query is run with Rails named binds (`sanitize_sql_array` / `find_by_sql`), which expand an array into a comma-separated list, hence `IN (:have)` rather than `= ANY(:have)`. An empty `ingredient_ids[]` is handled before the query (empty result), because `IN ()` is invalid SQL and the interface requires at least one ingredient anyway.

**Per-missing-count totals** come from a second query over the same CTEs (`SELECT missing_count, COUNT(*) FROM scored WHERE missing_count <= 2 GROUP BY missing_count`). The counts query does not select `missing_names`, so PostgreSQL does not build the arrays there.

*Alternatives:* a response grouped by number of missing ingredients with per-group pagination (several queries or window functions for the same rendering); a precomputed `missing_count` column (impossible, it depends on the user); totals in the same query through window functions (`COUNT(*) FILTER (WHERE missing_count = 0) OVER ()`, one per group), which avoids computing the CTEs twice but repeats the totals on every row, returns no totals for an empty page and is harder to read, for a gain of a few milliseconds at this scale.

### D6. Ingredient search: `ILIKE` + `word_similarity`

```sql
WITH terms AS (
  SELECT id, name AS term, FALSE AS is_alias FROM ingredients
  UNION ALL
  SELECT id, alias, TRUE FROM ingredients CROSS JOIN LATERAL unnest(aliases) AS alias
),
matches AS (
  SELECT DISTINCT ON (id) id, CASE WHEN is_alias THEN term END AS matched_alias,
         term ILIKE :q || '%' AS starts_with, term ILIKE '%' || :q || '%' AS contains, :q <<-> term AS distance
  FROM terms
  WHERE term ILIKE '%' || :q || '%' OR (length(:q) >= 4 AND :q <% term)
  ORDER BY id, starts_with DESC, contains DESC, distance, is_alias, length(term)
)
SELECT ingredients.*, matched_alias FROM matches JOIN ingredients USING (id)
ORDER BY starts_with DESC, contains DESC, distance,
         (SELECT count(*) FROM recipe_ingredients ri WHERE ri.ingredient_id = ingredients.id) DESC,
         length(name), name
LIMIT 10;
```

The search covers names and aliases: "spaghetti" finds "pasta", "scallion" finds "green onion". Each ingredient is kept once, with its best matching term (the name wins over an alias that matches as well), and the response gives the alias that matched so the interface can show "pasta (spaghetti)". Measured at 7–13 ms per call from Rails on the full import.

Terms containing the input come before terms found only by similarity, which `<<->` alone does not guarantee for a partial word. Equally close names are then ranked by the number of recipe lines using them: 29 names contain "chee", all equally close, and ranking by length would keep the 10 shortest and leave out "cheddar cheese" (772 lines); by usage, "chee" gives cheese, parmesan, cheddar, mozzarella, cream cheese… The count runs only on the filtered candidates through the index on `recipe_ingredients.ingredient_id`: measured at about 2–4 ms against 1.5–2.5 ms by length, on the full import. Length, then name, settle the remaining ties (for example before any import, when every count is 0).

`word_similarity` compares the input with the closest portion of the name (suited to short input against multi-word names), unlike `similarity`, which penalizes long names. Threshold `pg_trgm.word_similarity_threshold = 0.5`, set with `SET LOCAL` for the query. The GIN trigram index serves both `ILIKE '%…%'` and `<%`. A trial on a sample gives: "tomatoe" → tomato (0.75), "chedar" → cheddar cheese (0.71, other cheeses at 0.43), "mozarela" → mozzarella cheese (0.55); "to" would surface "potato" (0.33), hence the 4-character minimum.

The threshold was validated on the full vocabulary and import with 30 common typos (tomatoe, chedar, mozarela, parmasan, brocoli, zuchini, cinamon, avacado, jalepeno, worchestershire, mayonaise, corriander…). At 0.5, 28 find the intended ingredient among the 10 results, 23 of them first. At 0.4, 29 do ("avacado" is added), but similarity-only results on correctly spelled short words (lime, rice, salt, beef, corn, milk, pork, mint, kale) more than double, from 9 to 21. At 0.6, only 21 do (mozarela, parmasan, jalepeno, chiken, pinapple… are lost). The threshold stays at 0.5. Two typos are missed: "avacado" (0.45) and the letter swap "onoin" (0.33), which trigrams handle poorly.

**Index use.** The GIN trigram index on `ingredients.name` is not used today: `EXPLAIN` shows sequential scans of `ingredients` and an `unnest` of the aliases, and the only index read is the one on `recipe_ingredients.ingredient_id`, for the usage count. With about 600 ingredients and 1,000 terms, the planner prefers a full scan, as it already did before aliases were searched; the `UNION ALL` over `unnest(aliases)` would also keep aliases out of any index. Measured on the full import for "spag", the filter takes about 3 ms; on a test table of terms with its own trigram index it takes 2.4 ms, still with a sequential scan chosen by the planner, and 0.1 ms with the index forced (`enable_seqscan = off`): the planner underestimates the cost of computing `word_similarity` on every row. Against 7–13 ms per call from Rails and a 200 ms debounce, the gain is not noticeable, so the query stays as it is for the MVP. The index on `name` is kept: it costs almost nothing (written only at import), and the planner can push the filter into the name branch of the `UNION ALL` once the table is large enough.

**Possible evolution, if the vocabulary grows to a few thousand terms:** a materialized view `ingredient_terms (ingredient_id, term, is_alias)`, derived from `ingredients` (one row for the name and one per alias), with a GIN `gin_trgm_ops` index on `term`, refreshed at the end of `recipes:import`; the search would filter the view instead of the `UNION ALL`, with no change to the ranking, the API or the interface. A view rather than a table because these terms are not business data: they are derived from `ingredients.aliases`, which stays the single source. Its costs are the reason it is deferred: Rails' `schema.rb` cannot describe a materialized view, so the project would move to `db/structure.sql` (or add the Scenic gem), and any change to ingredients outside the import would need a refresh.

*Alternatives:* `ILIKE` alone (a typo yields an empty list); `similarity` / `%` (penalizes multi-word names); Levenshtein distance (`fuzzystrmatch`, not indexable); for the alias terms, a regular `ingredient_terms` table filled by the import (indexable, compatible with `schema.rb`, but it stores search data with no business meaning as a second copy of the aliases) or a `search_text` column concatenating name and aliases on `ingredients` (indexable, but the matching term and the ranking then have to be recomputed in a second step).

### D7. API

| Endpoint | Parameters | Response |
|---|---|---|
| `GET /api/ingredients` | `q` | `[{id, name, matched_alias}]` (10 max; `matched_alias` is `null` when the name matched) |
| `GET /api/recipes` | `ingredient_ids[]`, `pantry` (default `true`), `page` | `{recipes: [{id, title, image_url, rating, total_time, raw_category, missing_count, missing: [names], other_count}], counts: {"0": n, "1": n, "2": n}, total, page}` |
| `GET /api/recipes/:id` | `ingredient_ids[]`, `pantry` | recipe + `ingredients: [{text, status: have|missing|pantry|other}]` + `have_count`, `known_count`; 404 if not found |

Plain JSON serialization in controllers (or dedicated objects), with no additional library.

### D8. Front end

A single page with two screens, following the mockups. A home screen, centered, where the user builds their list in a "My ingredients" panel (Mantine combobox with removable pills, "Clear all", quick add, pantry basics switch), then clicks "Show recipes". The button shows no total: a line below it separates the recipes ready to cook from those missing 1 or 2 ingredients ("53 ready to cook · 787 missing 1 or 2 ingredients", or "None ready to cook yet · …"), and the results title counts the ready recipes only ("53 recipes ready to cook", then "787 more missing 1 or 2 ingredients"). A single total, as in the mockup, read as "recipes I can cook" even when none was ready. A results screen, with the same panel in a column next to a results list in sections titled by number of missing ingredients, with "Show more". Ingredient names are shown as they are in the vocabulary (lowercase, singular). Quick add offers six ingredients a meal is built around: egg, milk, chicken breast, tomato, pasta and rice, each used by 369 to 2,686 recipes. Onion and garlic, although among the most frequent, are left out: they are nearly always on hand and do not decide the recipe. Six keeps quick add to three short lines on mobile. Details open in a modal (full screen on mobile) to keep the results state. State lives in React hooks; API requests go through TanStack Query (React Query), which cancels outdated requests, keeps results in cache (they only change at import) and will handle "Show more" pagination; ingredient search is debounced; suggestions are recomputed whenever the list or the switch changes. A placeholder image is shown when loading fails. Responsive layout through Mantine components, with no custom theme beyond the primary color.

*Alternatives:* a router with a dedicated details page (useful for sharing a link, not required); a state management library (unnecessary at this scale); plain `fetch` in custom hooks, workable for the autocomplete alone but which would mean hand-writing cancellation, loading and error states, and page accumulation for the suggestions (about 10 kB gzipped saved).

### D9. Deployment as the last step

Deployment happens at the end of the project. Choices D1 (relative calls, configuration through environment variables) and D4 (explicit, idempotent import) keep it possible on any host: multi-stage Docker image (front-end build copied into `backend/public`), migrations at release, import run once by hand.

**Host: Heroku**, a Basic dyno (always on, 512 MB) and Heroku Postgres Essential-0 (1 GB, `pg_trgm` available), about 12 $ a month at most, billed by the hour. The project is reviewed at an unknown time within two weeks of being shared, so the host must not expire or sleep: Render's free plan sleeps (about a minute to wake up), Railway's trial ends after 30 days or 5 $ of usage, whichever comes first. Measured memory fits the dyno: 112–116 MB for the server under load, 155 MB at the peak of `recipes:import`, which runs in a one-off dyno.

**Image** (`Dockerfile` at the repository root, built by Heroku through `heroku.yml`): a Node stage builds the front end; a full Ruby stage installs the gems (the `pg` gem ships a precompiled `libpq`, so no system package is installed); the final slim Ruby stage gets the gems, the back end and the front-end build, and runs Puma as a non-root user. The hashed files of the build (`assets/`) are served from `public/` by Rails with a one-year cache. `index.html` is set apart in the Node stage, copied to `app/views/frontend/` rather than `public/`, and served by `FrontendController`, at `/` and as the fallback for any other HTML page outside `/api/`, with `Cache-Control: no-cache`: otherwise the one-year cache would keep an old `index.html` pointing to assets removed by the next deployment. `heroku.yml` runs `bin/rails db:migrate` in the release phase. It is never moved or deleted in the final stage: Heroku's runtime does not apply Docker's deletion markers (whiteout files) across layers, so a file removed in a later layer is still served.

*Alternatives:* Fly.io for the app with Neon for the database (also always on, slightly cheaper, but two accounts and more configuration); Render with Neon (free, but sleeps); Heroku buildpacks instead of Docker (no Dockerfile, but two buildpacks to combine and an image that cannot be built and tested locally).

### D10. Bonus: normalized category

Not part of the MVP. Documented because "It's dinner time!" makes a "main dishes" filter directly relevant: without it, someone with eggs, milk and flour first sees muffins and pancakes.

- **Taxonomy:** `category` column on `recipes`, from a closed set: `breakfast`, `starter`, `main`, `side`, `dessert`, `bread`, `other`; `NULL` when unclassified. Four values (breakfast, starter, main, dessert) are not enough for this dataset: breads are ~13% of recipes, side dishes are common, and some recipes are not dishes at all (sauces, seasonings, drinks, pet treats).
- **Reference file:** `backend/db/data/categories.yml`, versioned: ordered keyword rules per category, plus explicit overrides for raw categories the rules get wrong (e.g. "Egg Salad" → `starter`).
- **Classification at import:** (1) rules applied to `raw_category`; (2) otherwise rules applied to the title; (3) otherwise `NULL`. The import reports the share classified by each source and the most frequent unclassified raw categories, so that rules and overrides can be enriched.
- **Prototype figures** (7 rules, ~60 keywords): 76.6% classified through the raw category, 15.4% through the title, 8.0% unclassified (mostly "Everyday Cooking", cuisines and diets).
- **Rule order is a product decision:** "Chicken Soup" (starter or main?), "Chocolate Muffins" (dessert or breakfast?). Ambiguous cases go to overrides; some will remain debatable.
- **Exposure:** a `category` filter on `GET /api/recipes` and a category selector in the interface, both optional.

*Alternatives:* manual mapping of each raw category (400 categories for 87% coverage: not sustainable); a `categories` table with a foreign key (the mapping is not always per raw category, because of the title fallback); offline LLM classification of title and ingredients, reviewed and versioned (could cover the last ~8%, but opaque and costly to review; an explicit unclassified bucket is preferred).

## Risks / Trade-offs

- [Unlinked lines are ignored: a recipe can be "ready" while requiring a product missing from the vocabulary] → the card shows "+N other item(s)" and the details show these lines as "other"; the coverage report guides vocabulary enrichment.
- [An "A and B" line is linked to a single ingredient] → mostly basics ("salt and pepper") or alternatives ("butter or margarine"), with no effect on missing counts; documented limitation.
- [Merging substitutable ingredients: less precision] → deliberate choice in favor of "what can I cook tonight"; explicit, documented curation rule.
- [Approximate search: letter swaps ("onoin") are poorly tolerated] → limitation documented in the README.
- [Similarity threshold: a compromise between typos found and noise on short words] → validated on the full vocabulary with 30 common typos (D6); two are still missed.
- [Trigram index unused by the planner at this size (about 600 ingredients, 1,000 terms), and alias search not indexable] → accepted for the MVP (about 3 ms per search); a materialized view of searchable terms is the planned evolution (D6).
- [External images unavailable] → placeholder visual; check a sample of URLs early.
- [Bonus category classification: debatable cases and ~8% unclassified] → explicit overrides, visible "unclassified" bucket rather than a forced guess.
- [Deployment at the end: build or remote import problems discovered late] → keep a time buffer; a demo video is accepted as a last resort.

## Migration Plan

No existing data to migrate. Setup: Rails migrations, then `rails recipes:import` (loads the vocabulary and the recipes). Rollback: full reimport, since the import is idempotent.

## Open Questions

None.
