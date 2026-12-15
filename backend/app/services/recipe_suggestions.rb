class RecipeSuggestions
  PER_PAGE = 20
  MAX_MISSING = 2

  Result = Data.define(:recipes, :counts, :missing_names, :page) do
    def total
      counts.values.sum
    end
  end

  SCORED_SQL = <<~SQL
    WITH candidates AS (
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
             COUNT(*) FILTER (WHERE ri.ingredient_id IS NULL) AS other_count
      FROM recipe_ingredients ri
      LEFT JOIN ingredients i ON i.id = ri.ingredient_id
      WHERE ri.recipe_id IN (SELECT recipe_id FROM candidates)
      GROUP BY ri.recipe_id
    )
  SQL

  PAGE_SQL = <<~SQL
    #{SCORED_SQL}
    SELECT r.*, s.missing_count, s.other_count
    FROM scored s
    JOIN recipes r ON r.id = s.id
    WHERE s.missing_count <= :max_missing
    ORDER BY s.missing_count, r.rating DESC, r.id
    LIMIT :limit OFFSET :offset
  SQL

  COUNTS_SQL = <<~SQL
    #{SCORED_SQL}
    SELECT missing_count, COUNT(*)
    FROM scored
    WHERE missing_count <= :max_missing
    GROUP BY missing_count
  SQL

  MISSING_NAMES_SQL = <<~SQL
    SELECT ri.recipe_id, i.name
    FROM recipe_ingredients ri
    JOIN ingredients i ON i.id = ri.ingredient_id
    WHERE ri.recipe_id IN (:recipe_ids)
      AND ri.ingredient_id NOT IN (:have)
      AND NOT (i.pantry AND :pantry_on)
    GROUP BY ri.recipe_id, i.name
    ORDER BY ri.recipe_id, MIN(ri.position)
  SQL

  def self.call(ingredient_ids:, pantry: true, page: 1)
    have = ingredient_ids.uniq
    empty_counts = (0..MAX_MISSING).index_with(0)
    return Result.new(recipes: [], counts: empty_counts, missing_names: {}, page:) if have.empty?

    binds = { have:, pantry_on: pantry, max_missing: MAX_MISSING }
    recipes = Recipe.find_by_sql([ PAGE_SQL, binds.merge(limit: PER_PAGE, offset: (page - 1) * PER_PAGE) ])
    counts = empty_counts.merge(
      ApplicationRecord.connection.select_rows(ApplicationRecord.sanitize_sql_array([ COUNTS_SQL, binds ])).to_h
    )
    Result.new(recipes:, counts:, missing_names: missing_names(recipes, binds), page:)
  end

  def self.missing_names(recipes, binds)
    return {} if recipes.empty?

    rows = ApplicationRecord.connection.select_rows(
      ApplicationRecord.sanitize_sql_array([ MISSING_NAMES_SQL, binds.merge(recipe_ids: recipes.map(&:id)) ])
    )
    rows.group_by(&:first).transform_values { |pairs| pairs.map(&:last) }
  end
  private_class_method :missing_names
end
