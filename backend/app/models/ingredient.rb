class Ingredient < ApplicationRecord
  SEARCH_LIMIT = 10
  FUZZY_SEARCH_MIN_LENGTH = 4
  WORD_SIMILARITY_THRESHOLD = 0.5
  USAGE_COUNT_SQL = "SELECT count(*) FROM recipe_ingredients WHERE recipe_ingredients.ingredient_id = ingredients.id".freeze

  has_many :recipe_ingredients, dependent: :restrict_with_exception

  validates :name, presence: true, uniqueness: true
  validates :pantry, inclusion: { in: [ true, false ] }

  def self.search(query)
    text = query.to_s.squish
    return [] if text.empty?

    escaped = sanitize_sql_like(text)
    matches = where("name ILIKE ?", "%#{escaped}%")
    matches = matches.or(where("? <% name", text)) if text.length >= FUZZY_SEARCH_MIN_LENGTH
    ranking = sanitize_sql_array(
      [ "name ILIKE ? DESC, name ILIKE ? DESC, ? <<-> name, (#{USAGE_COUNT_SQL}) DESC, length(name), name", "#{escaped}%", "%#{escaped}%", text ]
    )

    transaction do
      connection.execute(sanitize_sql_array([ "SET LOCAL pg_trgm.word_similarity_threshold = ?", WORD_SIMILARITY_THRESHOLD ]))
      matches.order(Arel.sql(ranking)).limit(SEARCH_LIMIT).to_a
    end
  end
end
