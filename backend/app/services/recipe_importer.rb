require "zlib"

class RecipeImporter
  Result = Data.define(:recipe_count, :line_count, :linked_line_count)

  BATCH_SIZE = 5_000

  def self.from_files(dataset_path:, vocabulary_path:)
    new(
      recipes: JSON.parse(Zlib::GzipReader.open(dataset_path, &:read)),
      vocabulary: YAML.load_file(vocabulary_path)
    )
  end

  def initialize(recipes:, vocabulary:)
    @recipes = recipes
    @vocabulary = vocabulary
  end

  def call
    ApplicationRecord.transaction do
      linker = IngredientLinker.from_terms(terms(upsert_ingredients))
      Recipe.delete_all

      recipe_rows = @recipes.map.with_index(1) { |recipe, id| recipe_row(recipe, id) }
      line_rows = @recipes.each.with_index(1).flat_map do |recipe, id|
        recipe["ingredients"].each.with_index(1).map do |raw_text, position|
          { recipe_id: id, position:, raw_text:, ingredient_id: linker.call(raw_text) }
        end
      end

      recipe_rows.each_slice(BATCH_SIZE) { |rows| Recipe.insert_all!(rows) }
      line_rows.each_slice(BATCH_SIZE) { |rows| RecipeIngredient.insert_all!(rows) }
      Recipe.connection.reset_pk_sequence!(Recipe.table_name)

      Result.new(
        recipe_count: recipe_rows.size,
        line_count: line_rows.size,
        linked_line_count: line_rows.count { |row| row[:ingredient_id] }
      )
    end
  end

  private

  def upsert_ingredients
    rows = @vocabulary.map { |entry| { name: entry["name"], pantry: entry.fetch("pantry", false) } }
    Ingredient.upsert_all(rows, unique_by: :name)
    Ingredient.where(name: rows.map { |row| row[:name] }).pluck(:name, :id).to_h
  end

  def terms(ids_by_name)
    @vocabulary.flat_map do |entry|
      [ entry["name"], *entry.fetch("aliases", []) ].map { |term| [ term, ids_by_name.fetch(entry["name"]) ] }
    end
  end

  def recipe_row(recipe, id)
    prep_time = recipe["prep_time"]
    cook_time = recipe["cook_time"]
    {
      id:,
      title: recipe["title"],
      prep_time:,
      cook_time:,
      total_time: prep_time.zero? && cook_time.zero? ? nil : prep_time + cook_time,
      rating: recipe["ratings"],
      raw_category: recipe["category"].presence,
      author: recipe["author"].presence,
      image_url: recipe["image"].presence
    }
  end
end
