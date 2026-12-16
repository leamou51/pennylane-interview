class IngredientSearch
  LIMIT = 10
  FUZZY_MIN_LENGTH = 4
  WORD_SIMILARITY_THRESHOLD = 0.5

  SQL = <<~SQL
    WITH terms AS (
      SELECT id, name AS term, FALSE AS is_alias FROM ingredients
      UNION ALL
      SELECT id, alias, TRUE FROM ingredients CROSS JOIN LATERAL unnest(aliases) AS alias
    ),
    matches AS (
      SELECT DISTINCT ON (id)
             id,
             CASE WHEN is_alias THEN term END AS matched_alias,
             term ILIKE :prefix AS starts_with,
             term ILIKE :contains AS contains,
             :text <<-> term AS distance
      FROM terms
      WHERE term ILIKE :contains
         OR (length(:text) >= :fuzzy_min_length AND :text <% term)
      ORDER BY id, term ILIKE :prefix DESC, term ILIKE :contains DESC, :text <<-> term, is_alias, length(term)
    )
    SELECT ingredients.*, matches.matched_alias
    FROM matches
    JOIN ingredients ON ingredients.id = matches.id
    ORDER BY
      matches.starts_with DESC,
      matches.contains DESC,
      matches.distance,
      (SELECT count(*)
         FROM recipe_ingredients
        WHERE recipe_ingredients.ingredient_id = ingredients.id) DESC,
      length(ingredients.name),
      ingredients.name
    LIMIT :limit
  SQL

  def self.call(query)
    text = query.to_s.squish
    return [] if text.empty?

    escaped = ApplicationRecord.sanitize_sql_like(text)
    ApplicationRecord.transaction do
      ApplicationRecord.connection.execute(
        ApplicationRecord.sanitize_sql_array([ "SET LOCAL pg_trgm.word_similarity_threshold = ?", WORD_SIMILARITY_THRESHOLD ])
      )
      Ingredient.find_by_sql(
        [ SQL, { text:, prefix: "#{escaped}%", contains: "%#{escaped}%", fuzzy_min_length: FUZZY_MIN_LENGTH, limit: LIMIT } ]
      )
    end
  end
end
