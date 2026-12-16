require "zlib"

class RecipeImporter
  Result = Data.define(:recipe_count, :line_count, :linked_line_count, :unlinked_line_counts) do
    def link_rate
      line_count.zero? ? 0.0 : linked_line_count.fdiv(line_count)
    end

    def most_frequent_unlinked(limit)
      unlinked_line_counts.sort_by { |line, count| [ -count, line ] }.first(limit)
    end

    def coverage_report(limit)
      [
        format("%.1f%% of ingredient lines linked (%d of %d)", 100 * link_rate, linked_line_count, line_count),
        "#{limit} most frequent unlinked lines:",
        *most_frequent_unlinked(limit).map { |line, count| format("%6d  %s", count, line) }
      ].join("\n")
    end
  end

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
      ids_by_name = upsert_ingredients
      linker = IngredientLinker.from_terms(terms(ids_by_name))
      Recipe.delete_all
      Ingredient.where.not(id: ids_by_name.values).delete_all

      recipe_rows = []
      line_rows = []
      @recipes.each.with_index(1) do |recipe, id|
        recipe_rows << recipe_row(recipe, id)
        recipe["ingredients"].each.with_index(1) do |raw_text, position|
          line_rows << { recipe_id: id, position:, raw_text:, ingredient_id: linker.call(raw_text) }
        end
      end

      recipe_rows.each_slice(BATCH_SIZE) { |rows| Recipe.insert_all!(rows) }
      line_rows.each_slice(BATCH_SIZE) { |rows| RecipeIngredient.insert_all!(rows) }
      Recipe.connection.reset_pk_sequence!(Recipe.table_name)

      Result.new(
        recipe_count: recipe_rows.size,
        line_count: line_rows.size,
        linked_line_count: line_rows.count { |row| row[:ingredient_id] },
        unlinked_line_counts: line_rows.reject { |row| row[:ingredient_id] }.map { |row| row[:raw_text] }.tally
      )
    end
  end

  private

  def upsert_ingredients
    rows = @vocabulary.map { |entry| { name: entry["name"], pantry: entry.fetch("pantry", false), aliases: entry.fetch("aliases", []) } }
    Ingredient.upsert_all(rows, unique_by: :name, returning: %w[name id]).rows.to_h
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
