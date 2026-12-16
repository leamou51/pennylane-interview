require "rails_helper"
require "zlib"

RSpec.describe RecipeImporter do
  dataset = JSON.parse(Zlib::GzipReader.open(Rails.root.join("db/data/recipes-en.json.gz"), &:read))
  vocabulary = YAML.load_file(Rails.root.join("db/data/ingredients.yml"))

  let(:cornbread) { dataset.find { |recipe| recipe["title"] == "Golden Sweet Cornbread" } }
  let(:unknown_time) { dataset.find { |recipe| recipe["prep_time"].zero? && recipe["cook_time"].zero? } }
  let(:no_cook) { dataset.find { |recipe| recipe["prep_time"] == 10 && recipe["cook_time"].zero? } }
  let(:no_category) { dataset.find { |recipe| recipe["category"] == "" } }
  let(:recipes) { [ cornbread, unknown_time, no_cook, no_category ] }

  subject(:importer) { described_class.new(recipes:, vocabulary:) }

  it "imports a recipe with its total time, rating and ordered lines" do
    importer.call

    recipe = Recipe.find_by!(title: "Golden Sweet Cornbread")
    expect(recipe).to have_attributes(prep_time: 10, cook_time: 25, total_time: 35, rating: BigDecimal("4.74"), raw_category: "Cornbread", author: "bluegirl")
    expect(recipe.image_url).to start_with("https://")
    expect(recipe.recipe_ingredients.map(&:position)).to eq((1..8).to_a)
    expect(recipe.recipe_ingredients.map(&:raw_text)).to eq(cornbread["ingredients"])
  end

  it "stores no total time when prep and cook times are both 0" do
    importer.call

    expect(Recipe.find_by!(title: unknown_time["title"])).to have_attributes(prep_time: 0, cook_time: 0, total_time: nil)
  end

  it "stores the prep time as total time for a no-cook recipe" do
    importer.call

    expect(Recipe.find_by!(title: no_cook["title"])).to have_attributes(prep_time: 10, cook_time: 0, total_time: 10)
  end

  it "stores an empty dataset category as no raw category" do
    importer.call

    expect(Recipe.find_by!(title: no_category["title"]).raw_category).to be_nil
  end

  it "creates no duplicates when run twice" do
    importer.call
    counts = [ Recipe.count, RecipeIngredient.count, Ingredient.count ]
    ids = Recipe.order(:id).pluck(:id, :title)

    result = described_class.new(recipes:, vocabulary:).call

    expect([ Recipe.count, RecipeIngredient.count, Ingredient.count ]).to eq(counts)
    expect(Recipe.order(:id).pluck(:id, :title)).to eq(ids)
    expect(result.recipe_count).to eq(4)
    expect(result.line_count).to eq(recipes.sum { |recipe| recipe["ingredients"].size })
  end

  it "deletes the ingredients removed from the vocabulary" do
    described_class.new(recipes:, vocabulary: vocabulary + [ { "name" => "durian", "pantry" => false } ]).call
    expect(Ingredient.exists?(name: "durian")).to be(true)

    importer.call

    expect(Ingredient.exists?(name: "durian")).to be(false)
    expect(Ingredient.count).to eq(vocabulary.size)
  end

  it "loads the vocabulary with its pantry flags" do
    importer.call

    expect(Ingredient.count).to eq(vocabulary.size)
    expect(Ingredient.find_by!(name: "salt").pantry).to be(true)
    expect(Ingredient.find_by!(name: "garlic").pantry).to be(false)
  end

  it "links lines to ingredients and keeps unrecognized lines unlinked" do
    importer.call

    lines = Recipe.find_by!(title: "Golden Sweet Cornbread").recipe_ingredients.includes(:ingredient)
    expect(lines.map { |line| line.ingredient&.name }).to all(be_present)
    expect(lines.find { |line| line.raw_text.include?("cornmeal") }.ingredient.name).to eq("cornmeal")
  end

  it "keeps the raw text of a line it cannot link" do
    toothpicks = cornbread.merge("title" => "With toothpicks", "ingredients" => [ "12 toothpicks" ])
    described_class.new(recipes: [ toothpicks ], vocabulary:).call

    line = Recipe.find_by!(title: "With toothpicks").recipe_ingredients.sole
    expect(line).to have_attributes(raw_text: "12 toothpicks", ingredient_id: nil)
  end

  describe "coverage report" do
    let(:recipes) do
      [ cornbread.merge("ingredients" => [ "1 egg", "12 toothpicks", "aluminum foil", "12 toothpicks", "3 cloves garlic" ]) ]
    end

    it "gives the share of linked lines and the unlinked lines by frequency" do
      result = importer.call

      expect(result.link_rate).to eq(2.0 / 5)
      expect(result.most_frequent_unlinked(50)).to eq([ [ "12 toothpicks", 2 ], [ "aluminum foil", 1 ] ])
    end

    it "keeps only the requested number of unlinked lines" do
      expect(importer.call.most_frequent_unlinked(1)).to eq([ [ "12 toothpicks", 2 ] ])
    end

    it "prints the percentage and the counted unlinked lines" do
      expect(importer.call.coverage_report(50).lines.map(&:strip)).to eq(
        [ "40.0% of ingredient lines linked (2 of 5)", "50 most frequent unlinked lines:", "2  12 toothpicks", "1  aluminum foil" ]
      )
    end
  end

  it "lets new recipes be created after the import" do
    importer.call

    expect(Recipe.create!(title: "New", prep_time: 1, cook_time: 1, rating: 4).id).to eq(recipes.size + 1)
  end
end
