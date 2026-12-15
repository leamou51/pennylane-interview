class RecipeAvailability
  Line = Data.define(:text, :status)
  Result = Data.define(:lines, :have_count, :known_count)

  def self.call(recipe, ingredient_ids:, pantry:)
    have = ingredient_ids.to_set
    recipe_lines = recipe.recipe_ingredients.includes(:ingredient).to_a
    known = recipe_lines.filter_map(&:ingredient).reject(&:pantry).uniq

    Result.new(
      lines: recipe_lines.map { |line| Line.new(text: line.raw_text, status: status(line.ingredient, have, pantry)) },
      have_count: known.count { |ingredient| have.include?(ingredient.id) },
      known_count: known.size
    )
  end

  def self.status(ingredient, have, pantry)
    return "other" if ingredient.nil?
    return "have" if have.include?(ingredient.id)
    return "pantry" if ingredient.pantry && pantry

    "missing"
  end
  private_class_method :status
end
