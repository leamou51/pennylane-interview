require "rails_helper"

RSpec.describe RecipeSuggestions do
  def ingredient(name, pantry: false)
    Ingredient.find_or_create_by!(name:) { |created| created.pantry = pantry }
  end

  def create_recipe(title, lines, rating: 4.0)
    recipe = Recipe.create!(title:, prep_time: 10, cook_time: 10, total_time: 20, rating:)
    lines.each.with_index(1) do |name, position|
      recipe.recipe_ingredients.create!(position:, raw_text: name || "1 unrecognized item", ingredient: name && Ingredient.find_by!(name:))
    end
    recipe
  end

  def suggest(*names, pantry: true, page: 1)
    described_class.call(ingredient_ids: names.map { |name| Ingredient.find_by!(name:).id }, pantry:, page:)
  end

  def missing_counts(result)
    result.recipes.to_h { |recipe| [ recipe.title, recipe.missing_count ] }
  end

  before do
    %w[egg milk bacon garlic onion tomato cheese pasta rice beef].each { |name| ingredient(name) }
    %w[salt butter flour].each { |name| ingredient(name, pantry: true) }
  end

  describe "counting missing ingredients" do
    before { create_recipe("Omelette", [ "egg", "milk", "bacon", "salt" ]) }

    it "counts no missing ingredient when the user has everything, with pantry basics on" do
      expect(missing_counts(suggest("egg", "milk", "bacon"))).to eq("Omelette" => 0)
    end

    it "counts pantry basics as missing when pantry basics are off" do
      expect(missing_counts(suggest("egg", "milk", "bacon", pantry: false))).to eq("Omelette" => 1)
    end

    it "does not count a pantry basic the user selected, with pantry basics off" do
      expect(missing_counts(suggest("egg", "milk", "bacon", "salt", pantry: false))).to eq("Omelette" => 0)
    end

    it "never counts an unrecognized line, but counts it as other" do
      create_recipe("Garlic toast", [ "garlic", nil ])
      recipe = suggest("garlic").recipes.sole

      expect(recipe).to have_attributes(title: "Garlic toast", missing_count: 0, other_count: 1)
    end

    it "counts an ingredient on several lines once" do
      create_recipe("Garlic butter", [ "garlic", "butter", "butter" ])

      expect(missing_counts(suggest("garlic", pantry: false))).to eq("Garlic butter" => 1)
    end

    it "gives other_count 0 when every line is linked" do
      expect(suggest("egg").recipes.sole.other_count).to eq(0)
    end
  end

  describe "suggested recipes" do
    it "does not suggest a recipe with 3 missing ingredients" do
      create_recipe("Lasagna", [ "pasta", "beef", "tomato", "cheese" ])

      expect(suggest("pasta").recipes).to be_empty
      expect(missing_counts(suggest("pasta", "beef"))).to eq("Lasagna" => 2)
    end

    it "does not suggest a recipe made only of pantry basics" do
      create_recipe("Roux", [ "butter", "flour" ])

      expect(suggest("egg", "salt").recipes).to be_empty
    end

    it "does not suggest a recipe sharing only a pantry basic with the user" do
      create_recipe("Salted rice", [ "rice", "salt" ])

      expect(suggest("salt").recipes).to be_empty
    end

    it "returns nothing for an empty ingredient list" do
      create_recipe("Omelette", [ "egg" ])
      result = described_class.call(ingredient_ids: [])

      expect(result.recipes).to be_empty
      expect(result.counts).to eq(0 => 0, 1 => 0, 2 => 0)
    end
  end

  describe "ranking" do
    it "ranks ready-to-cook recipes before better rated recipes with a missing ingredient" do
      create_recipe("Missing one", [ "egg", "milk" ], rating: 5.0)
      create_recipe("Ready", [ "egg" ], rating: 4.2)

      expect(suggest("egg").recipes.map(&:title)).to eq([ "Ready", "Missing one" ])
    end

    it "ranks recipes with the same number of missing ingredients by decreasing rating" do
      create_recipe("Rated 4.5", [ "egg", "milk" ], rating: 4.5)
      create_recipe("Rated 4.8", [ "egg", "bacon" ], rating: 4.8)

      expect(suggest("egg").recipes.map(&:title)).to eq([ "Rated 4.8", "Rated 4.5" ])
    end
  end

  describe "pagination and counts" do
    before do
      9.times { |index| create_recipe("Ready #{index}", [ "egg" ], rating: 4.0) }
      167.times { |index| create_recipe("Missing #{index}", [ "egg", "milk" ], rating: 3.0 + (index % 20) / 10.0) }
      create_recipe("Too many", [ "egg", "milk", "bacon", "garlic" ])
    end

    it "returns the first 20 ranked recipes and per-missing-count totals adding up to the total" do
      result = suggest("egg")

      expect(result.recipes.size).to eq(20)
      expect(result.recipes.first(9).map(&:missing_count)).to all(eq(0))
      expect(result.counts).to eq(0 => 9, 1 => 167, 2 => 0)
      expect(result.total).to eq(176)
    end

    it "returns the next 20 ranked recipes on the next page, with no duplicate" do
      pages = (1..9).map { |page| suggest("egg", page:).recipes }

      expect(pages[1].size).to eq(20)
      expect(pages.last.size).to eq(16)
      expect(pages.flatten.map(&:id).uniq.size).to eq(176)
      expect(pages.flatten.map { |recipe| [ recipe.missing_count, -recipe.rating, recipe.id ] }).to eq(
        pages.flatten.map { |recipe| [ recipe.missing_count, -recipe.rating, recipe.id ] }.sort
      )
    end
  end
end
