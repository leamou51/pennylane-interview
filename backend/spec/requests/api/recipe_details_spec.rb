require "rails_helper"

RSpec.describe "GET /api/recipes/:id", type: :request do
  let!(:egg) { Ingredient.create!(name: "egg") }
  let!(:milk) { Ingredient.create!(name: "milk") }
  let!(:spaghetti_squash) { Ingredient.create!(name: "spaghetti squash") }
  let!(:parmesan) { Ingredient.create!(name: "parmesan cheese") }
  let!(:basil) { Ingredient.create!(name: "basil") }
  let!(:salt) { Ingredient.create!(name: "salt", pantry: true) }

  let!(:recipe) do
    Recipe.create!(
      title: "Spaghetti squash gratin", prep_time: 15, cook_time: 45, total_time: 60, rating: 4.62,
      raw_category: "Side Dish", author: "chef", image_url: "https://example.com/gratin.jpg"
    ).tap do |created|
      [
        [ "1 spaghetti squash, halved", spaghetti_squash ],
        [ "2 eggs", egg ],
        [ "1 cup milk", milk ],
        [ "½ teaspoon salt", salt ],
        [ "½ cup grated Parmesan cheese", parmesan ],
        [ "1 egg yolk", egg ],
        [ "1 sheet parchment paper", nil ],
        [ "2 tablespoons chopped fresh basil", basil ]
      ].each.with_index(1) do |(raw_text, ingredient), position|
        created.recipe_ingredients.create!(position:, raw_text:, ingredient:)
      end
    end
  end

  def details(**params)
    get "/api/recipes/#{recipe.id}", params: params
    expect(response).to have_http_status(:ok)
    response.parsed_body
  end

  def statuses(body)
    body["ingredients"].to_h { |line| [ line["text"], line["status"] ] }
  end

  it "returns the recipe with all its lines in their original order" do
    body = details(ingredient_ids: [ egg.id, milk.id, parmesan.id, basil.id ])

    expect(body.except("ingredients")).to eq(
      "id" => recipe.id, "title" => "Spaghetti squash gratin", "image_url" => "https://example.com/gratin.jpg", "rating" => 4.62,
      "raw_category" => "Side Dish", "author" => "chef", "prep_time" => 15, "cook_time" => 45, "total_time" => 60,
      "have_count" => 4, "known_count" => 5
    )
    expect(body["ingredients"].map { |line| line["text"] }).to eq(recipe.recipe_ingredients.map(&:raw_text))
  end

  it "gives each line its status with pantry basics on" do
    body = details(ingredient_ids: [ egg.id ])

    expect(statuses(body)).to eq(
      "1 spaghetti squash, halved" => "missing",
      "2 eggs" => "have",
      "1 cup milk" => "missing",
      "½ teaspoon salt" => "pantry",
      "½ cup grated Parmesan cheese" => "missing",
      "1 egg yolk" => "have",
      "1 sheet parchment paper" => "other",
      "2 tablespoons chopped fresh basil" => "missing"
    )
  end

  it "marks pantry basics as missing when pantry basics are off" do
    expect(statuses(details(ingredient_ids: [ egg.id ], pantry: "false"))["½ teaspoon salt"]).to eq("missing")
  end

  it "marks a pantry basic the user selected as have" do
    expect(statuses(details(ingredient_ids: [ salt.id ], pantry: "false"))["½ teaspoon salt"]).to eq("have")
  end

  it "counts the recognized non-basic ingredients the user has, each once" do
    expect(details(ingredient_ids: [ egg.id, milk.id, parmesan.id, basil.id ])).to include("have_count" => 4, "known_count" => 5)
    expect(details(ingredient_ids: [ salt.id ])).to include("have_count" => 0, "known_count" => 5)
  end

  it "works without ingredients" do
    body = details

    expect(body).to include("have_count" => 0, "known_count" => 5)
    expect(statuses(body).values.tally).to eq("missing" => 6, "pantry" => 1, "other" => 1)
  end

  it "responds 404 for a nonexistent recipe" do
    get "/api/recipes/#{recipe.id + 1000}"

    expect(response).to have_http_status(:not_found)
    expect(response.parsed_body).to eq("error" => "Recipe not found")
  end
end
