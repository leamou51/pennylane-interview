require "rails_helper"

RSpec.describe "GET /api/recipes", type: :request do
  let!(:egg) { Ingredient.create!(name: "egg") }
  let!(:milk) { Ingredient.create!(name: "milk") }
  let!(:spaghetti_squash) { Ingredient.create!(name: "spaghetti squash") }
  let!(:salt) { Ingredient.create!(name: "salt", pantry: true) }

  def create_recipe(title, ingredients, rating: 4.0, **attributes)
    recipe = Recipe.create!(title:, prep_time: 10, cook_time: 20, total_time: 30, rating:, **attributes)
    ingredients.each.with_index(1) do |ingredient, position|
      recipe.recipe_ingredients.create!(position:, raw_text: ingredient&.name || "1 sheet parchment paper", ingredient:)
    end
    recipe
  end

  it "returns the recipes with their card fields, the counts, the total and the page" do
    ready = create_recipe("Omelette", [ egg, salt, nil ], rating: 4.74, raw_category: "Breakfast", image_url: "https://example.com/omelette.jpg")
    create_recipe("Squash custard", [ spaghetti_squash, egg, milk ], rating: 4.2, total_time: nil, prep_time: 0, cook_time: 0)

    get "/api/recipes", params: { ingredient_ids: [ egg.id ] }

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to eq(
      "recipes" => [
        {
          "id" => ready.id, "title" => "Omelette", "image_url" => "https://example.com/omelette.jpg", "rating" => 4.74,
          "total_time" => 30, "raw_category" => "Breakfast", "missing_count" => 0, "missing" => [], "other_count" => 1
        },
        {
          "id" => Recipe.find_by!(title: "Squash custard").id, "title" => "Squash custard", "image_url" => nil, "rating" => 4.2,
          "total_time" => nil, "raw_category" => nil, "missing_count" => 2, "missing" => [ "milk", "spaghetti squash" ], "other_count" => 0
        }
      ],
      "counts" => { "0" => 1, "1" => 0, "2" => 1 },
      "total" => 2,
      "page" => 1
    )
  end

  it "names a single missing ingredient" do
    create_recipe("Squash bake", [ spaghetti_squash, egg ])

    get "/api/recipes", params: { ingredient_ids: [ egg.id ] }

    expect(response.parsed_body["recipes"].sole).to include("missing_count" => 1, "missing" => [ "spaghetti squash" ])
  end

  it "names an ingredient appearing on several lines once" do
    create_recipe("Squash gratin", [ egg, spaghetti_squash, spaghetti_squash ])

    get "/api/recipes", params: { ingredient_ids: [ egg.id ] }

    expect(response.parsed_body["recipes"].sole).to include("missing_count" => 1, "missing" => [ "spaghetti squash" ])
  end

  it "counts pantry basics as missing when pantry is false" do
    create_recipe("Omelette", [ egg, salt ])

    get "/api/recipes", params: { ingredient_ids: [ egg.id ], pantry: "false" }

    expect(response.parsed_body["recipes"].sole).to include("missing_count" => 1, "missing" => [ "salt" ])
  end

  it "returns the requested page" do
    25.times { |index| create_recipe("Omelette #{index}", [ egg ]) }

    get "/api/recipes", params: { ingredient_ids: [ egg.id ], page: 2 }

    expect(response.parsed_body).to include("total" => 25, "page" => 2)
    expect(response.parsed_body["recipes"].size).to eq(5)
  end

  it "returns an empty result without ingredients" do
    create_recipe("Omelette", [ egg ])

    get "/api/recipes"

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to eq("recipes" => [], "counts" => { "0" => 0, "1" => 0, "2" => 0 }, "total" => 0, "page" => 1)
  end

  it "ignores ingredient ids that are not integers and duplicates" do
    create_recipe("Omelette", [ egg ])

    get "/api/recipes", params: { ingredient_ids: [ egg.id, egg.id, "abc", "" ] }

    expect(response.parsed_body["total"]).to eq(1)
  end

  it "falls back to the first page for an invalid page" do
    create_recipe("Omelette", [ egg ])

    get "/api/recipes", params: { ingredient_ids: [ egg.id ], page: "-3" }

    expect(response.parsed_body).to include("page" => 1, "total" => 1)
  end
end
