require "rails_helper"

RSpec.describe "GET /api/ingredients", type: :request do
  before do
    vocabulary = YAML.load_file(Rails.root.join("db/data/ingredients.yml"))
    Ingredient.insert_all!(vocabulary.map { |entry| { name: entry["name"], pantry: entry.fetch("pantry", false) } })
  end

  def search(query)
    get "/api/ingredients", params: { q: query }
    expect(response).to have_http_status(:ok)
    response.parsed_body.map { |ingredient| ingredient["name"] }
  end

  it "returns the id and name of each ingredient" do
    get "/api/ingredients", params: { q: "garlic" }

    expect(response.parsed_body.first).to eq("id" => Ingredient.find_by!(name: "garlic").id, "name" => "garlic")
  end

  it "returns partial matches" do
    expect(search("chee")).to include("cheddar cheese", "cream cheese")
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

  it "only returns names containing a short input" do
    results = search("to")

    expect(results).not_to be_empty
    expect(results).to all(include("to"))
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
