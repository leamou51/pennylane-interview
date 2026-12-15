class IngredientSearch
  LIMIT = 10
  FUZZY_MIN_LENGTH = 4
  WORD_SIMILARITY_THRESHOLD = 0.5
  USAGE_COUNT_SQL = "SELECT count(*) FROM recipe_ingredients WHERE recipe_ingredients.ingredient_id = ingredients.id".freeze

  def self.call(query)
    text = query.to_s.squish
    return [] if text.empty?

    escaped = Ingredient.sanitize_sql_like(text)
    matches = Ingredient.where("name ILIKE ?", "%#{escaped}%")
    matches = matches.or(Ingredient.where("? <% name", text)) if text.length >= FUZZY_MIN_LENGTH
    ranking = Ingredient.sanitize_sql_array(
      [ "name ILIKE ? DESC, name ILIKE ? DESC, ? <<-> name, (#{USAGE_COUNT_SQL}) DESC, length(name), name", "#{escaped}%", "%#{escaped}%", text ]
    )

    Ingredient.transaction do
      Ingredient.connection.execute(Ingredient.sanitize_sql_array([ "SET LOCAL pg_trgm.word_similarity_threshold = ?", WORD_SIMILARITY_THRESHOLD ]))
      matches.order(Arel.sql(ranking)).limit(LIMIT).to_a
    end
  end
end
