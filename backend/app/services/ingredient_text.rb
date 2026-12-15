module IngredientText
  UNCHANGED_WORDS = %w[molasses brussels].to_set.freeze

  SINGULAR_OVERRIDES = {
    "leaves" => "leaf",
    "olives" => "olive",
    "cloves" => "clove",
    "chilies" => "chili"
  }.freeze

  module_function

  def words(text)
    ActiveSupport::Inflector.transliterate(text.downcase).tr("-", " ").gsub(/[^a-z\s]/, " ").split
  end

  def singularize(word)
    return word if !word.end_with?("s") || UNCHANGED_WORDS.include?(word) || word.end_with?("us", "ss")

    SINGULAR_OVERRIDES.fetch(word) { word.singularize }
  end

  def normalize(text)
    words(text).map { |word| singularize(word) }
  end
end
