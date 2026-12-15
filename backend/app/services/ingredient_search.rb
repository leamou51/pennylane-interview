class IngredientSearch
  LIMIT = 10
  FUZZY_MIN_LENGTH = 4
  WORD_SIMILARITY_THRESHOLD = 0.5

  SQL = <<~SQL
    SELECT ingredients.*
    FROM ingredients
    WHERE name ILIKE :contains
       OR (length(:text) >= :fuzzy_min_length AND :text <% name)
    ORDER BY
      name ILIKE :prefix DESC,
      name ILIKE :contains DESC,
      :text <<-> name,
      (SELECT count(*)
         FROM recipe_ingredients
        WHERE recipe_ingredients.ingredient_id = ingredients.id) DESC,
      length(name),
      name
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
