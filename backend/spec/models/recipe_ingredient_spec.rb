require "rails_helper"

RSpec.describe RecipeIngredient, type: :model do
  let(:recipe) { Recipe.create!(title: "Golden Sweet Cornbread", prep_time: 10, cook_time: 25, total_time: 35, rating: 4.74) }

  it "can stay unlinked to an ingredient and keeps its raw text" do
    line = recipe.recipe_ingredients.create!(position: 1, raw_text: "1 pinch of something rare")

    expect(line.reload.ingredient).to be_nil
    expect(line.raw_text).to eq("1 pinch of something rare")
  end

  it "requires raw text" do
    expect(recipe.recipe_ingredients.build(position: 1, raw_text: "")).not_to be_valid
  end

  it "requires a position starting at 1" do
    expect(recipe.recipe_ingredients.build(position: 0, raw_text: "1 egg")).not_to be_valid
    expect(recipe.recipe_ingredients.build(position: 1, raw_text: "1 egg")).to be_valid
  end

  it "rejects a duplicate (recipe_id, position)" do
    recipe.recipe_ingredients.create!(position: 1, raw_text: "1 egg")
    duplicate = recipe.recipe_ingredients.build(position: 1, raw_text: "1 cup milk")

    expect(duplicate).not_to be_valid
    expect(duplicate.errors[:position]).to include("has already been taken")
  end

  it "enforces (recipe_id, position) uniqueness in the database" do
    recipe.recipe_ingredients.create!(position: 1, raw_text: "1 egg")

    expect {
      described_class.insert_all!([ { recipe_id: recipe.id, position: 1, raw_text: "1 cup milk" } ])
    }.to raise_error(ActiveRecord::RecordNotUnique)
  end

  it "allows the same position in another recipe" do
    recipe.recipe_ingredients.create!(position: 1, raw_text: "1 egg")
    other = Recipe.create!(title: "Pancakes", prep_time: 5, cook_time: 10, total_time: 15, rating: 4.5)

    expect(other.recipe_ingredients.build(position: 1, raw_text: "1 egg")).to be_valid
  end
end
