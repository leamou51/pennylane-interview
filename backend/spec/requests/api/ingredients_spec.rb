require "rails_helper"

RSpec.describe "GET /api/ingredients", type: :request do
  before do
    vocabulary = YAML.load_file(Rails.root.join("db/data/ingredients.yml"))
    Ingredient.insert_all!(vocabulary.map { |entry| { name: entry["name"], pantry: entry.fetch("pantry", false), aliases: entry.fetch("aliases", []) } })
  end

  def use_in_recipe(*names)
    recipe = Recipe.create!(title: "Test recipe", prep_time: 10, cook_time: 10, rating: 4)
    names.each.with_index(1) do |name, position|
      recipe.recipe_ingredients.create!(position:, raw_text: name, ingredient: Ingredient.find_by!(name:))
    end
  end

  def search(query)
    get "/api/ingredients", params: { q: query }
    expect(response).to have_http_status(:ok)
    response.parsed_body.map { |ingredient| ingredient["name"] }
  end

  it "returns the id and name of each ingredient" do
    get "/api/ingredients", params: { q: "garlic" }

    expect(response.parsed_body.first).to eq("id" => Ingredient.find_by!(name: "garlic").id, "name" => "garlic", "matched_alias" => nil)
  end

  it "finds an ingredient through one of its aliases and says which alias matched" do
    use_in_recipe("pasta")
    get "/api/ingredients", params: { q: "spaghetti" }

    expect(response.parsed_body.first).to include("name" => "pasta", "matched_alias" => "spaghetti")
    expect(search("spaghetti")).to include("spaghetti squash")
  end

  it "finds an alias with a typo" do
    expect(search("scalion")).to include("green onion")
  end

  it "returns an ingredient once even when several of its aliases match" do
    expect(search("pasta").count("pasta")).to eq(1)
  end

  it "prefers the name over an alias when both match" do
    get "/api/ingredients", params: { q: "tomato" }

    expect(response.parsed_body.first).to eq("id" => Ingredient.find_by!(name: "tomato").id, "name" => "tomato", "matched_alias" => nil)
  end

  it "returns partial matches, the most used first" do
    use_in_recipe("cheddar cheese", "cream cheese")

    expect(search("chee")).to include("cheddar cheese", "cream cheese")
  end

  it "ranks equally close names by the number of recipe lines using them" do
    use_in_recipe("cheddar cheese", "cheddar cheese", "cream cheese")
    results = search("chee")

    expect(results.first(3)).to eq([ "cheese", "cheddar cheese", "cream cheese" ])
    expect(results.index("cheddar cheese")).to be < results.index("blue cheese")
  end

  it "ranks unused names by length when nothing is imported" do
    expect(search("chee").first(3)).to eq([ "cheese", "blue cheese", "brie cheese" ])
  end

  it "returns at most 10 ingredients" do
    expect(search("chee").size).to eq(10)
  end

  it "ignores case" do
    expect(search("CHEDDAR")).to include("cheddar cheese")
  end

  it "returns an empty list when nothing matches" do
    expect(search("durian")).to eq([])
  end

  it "returns an empty list for empty or blank input" do
    expect(search("")).to eq([])
    expect(search("   ")).to eq([])
    get "/api/ingredients"
    expect(response.parsed_body).to eq([])
  end

  it "tolerates an extra letter" do
    expect(search("tomatoe")).to include("tomato")
  end

  it "tolerates a missing letter" do
    expect(search("chedar")).to include("cheddar cheese")
  end

  {
    "mozarela" => "mozzarella cheese",
    "parmasan" => "parmesan cheese",
    "brocoli" => "broccoli",
    "zuchini" => "zucchini",
    "cinamon" => "ground cinnamon",
    "jalepeno" => "jalapeno pepper",
    "worchestershire" => "worcestershire sauce",
    "mayonaise" => "mayonnaise",
    "corriander" => "ground coriander",
    "pinapple" => "pineapple"
  }.each do |typo, ingredient|
    it "finds #{ingredient.inspect} for the typo #{typo.inspect}" do
      expect(search(typo)).to include(ingredient)
    end
  end

  it "only returns names or aliases containing a short input" do
    get "/api/ingredients", params: { q: "to" }
    terms = response.parsed_body.map { |ingredient| ingredient["matched_alias"] || ingredient["name"] }

    expect(terms).not_to be_empty
    expect(terms).to all(include("to"))
  end

  it "treats LIKE wildcards as plain text" do
    expect(search("%")).to eq([])
    expect(search("_")).to eq([])
  end

  it "ranks names starting with the input first" do
    results = search("onion")

    expect(results.first).to eq("onion")
    expect(results.index("onion")).to be < results.index("green onion")
    expect(results.index("onion")).to be < results.index("red onion")
  end

  it "ranks names containing the input before approximate matches" do
    results = search("tomato")
    containing = results.take_while { |name| name.include?("tomato") }

    expect(containing).not_to be_empty
    expect(results.drop(containing.size)).to all(satisfy { |name| !name.include?("tomato") })
  end
end
