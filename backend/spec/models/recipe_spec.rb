require "rails_helper"

RSpec.describe Recipe, type: :model do
  def build_recipe(**attributes)
    described_class.new(title: "Golden Sweet Cornbread", prep_time: 10, cook_time: 25, total_time: 35, rating: 4.74, **attributes)
  end

  it "is valid with the dataset attributes" do
    expect(build_recipe(raw_category: "Cornbread", author: "bluegirl", image_url: "https://example.com/c.jpg")).to be_valid
  end

  it "allows an unknown total time and no raw category" do
    expect(build_recipe(prep_time: 0, cook_time: 0, total_time: nil, raw_category: nil)).to be_valid
  end

  it "requires a title" do
    expect(build_recipe(title: "")).not_to be_valid
  end

  it "rejects negative times and a rating above 5" do
    expect(build_recipe(prep_time: -1)).not_to be_valid
    expect(build_recipe(rating: 5.1)).not_to be_valid
  end

  describe "ingredient lines" do
    let(:recipe) { build_recipe.tap(&:save!) }
    let(:cornmeal) { Ingredient.create!(name: "cornmeal") }

    it "returns lines ordered by position, starting at 1" do
      recipe.recipe_ingredients.create!(position: 2, raw_text: "1 cup yellow cornmeal", ingredient: cornmeal)
      recipe.recipe_ingredients.create!(position: 3, raw_text: "1 pinch of something rare")
      recipe.recipe_ingredients.create!(position: 1, raw_text: "1 cup all-purpose flour")

      lines = recipe.reload.recipe_ingredients

      expect(lines.map(&:position)).to eq([ 1, 2, 3 ])
      expect(lines.map(&:raw_text).first).to eq("1 cup all-purpose flour")
      expect(recipe.ingredients).to eq([ cornmeal ])
    end

    it "deletes its lines with the recipe" do
      recipe.recipe_ingredients.create!(position: 1, raw_text: "1 cup all-purpose flour")

      expect { recipe.destroy! }.to change(RecipeIngredient, :count).by(-1)
    end
  end
end
