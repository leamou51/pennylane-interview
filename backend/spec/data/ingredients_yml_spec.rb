require "rails_helper"

RSpec.describe "db/data/ingredients.yml" do
  let(:entries) { YAML.load_file(Rails.root.join("db/data/ingredients.yml")) }
  let(:entries_by_name) { entries.index_by { |entry| entry["name"] } }

  def pantry?(name)
    entry = entries_by_name.fetch(name) { raise KeyError, "#{name.inspect} is not in the vocabulary" }
    entry.fetch("pantry", false)
  end

  def normalize(term)
    term.tr("-", " ").gsub(/[^a-z\s]/, " ").split.map { |word| IngredientLineCleaner.singularize(word) }.join(" ")
  end

  it "flags the pantry basics of the ingredient-catalog spec" do
    basics = [
      "salt", "black pepper", "dried basil", "dried oregano", "ground cinnamon", "paprika",
      "olive oil", "vegetable oil", "canola oil", "butter", "all-purpose flour",
      "white sugar", "brown sugar", "water"
    ]

    expect(basics.reject { |name| pantry?(name) }).to be_empty
  end

  it "does not flag fresh herbs and non-basic variants" do
    expect([ "basil", "sesame oil", "bread flour", "confectioners sugar" ].select { |name| pantry?(name) }).to be_empty
  end

  it "keeps yeast with its active dry yeast alias" do
    expect(entries_by_name.fetch("yeast")["aliases"]).to include("active dry yeast")
  end

  it "has unique lowercase names with a boolean pantry flag and a list of aliases" do
    expect(entries.map { |entry| entry["name"] }).to all(match(/\A[a-z][a-z0-9 '-]*\z/))
    expect(entries.map { |entry| entry["name"] }.uniq.size).to eq(entries.size)
    expect(entries.map { |entry| entry.fetch("pantry", false) }).to all(be(true).or(be(false)))
    expect(entries.map { |entry| entry.fetch("aliases", []) }).to all(be_an(Array))
  end

  it "maps every name and alias to a single entry once singular and plural forms are ignored" do
    owners = entries.flat_map do |entry|
      [ entry["name"], *entry.fetch("aliases", []) ].map { |term| [ normalize(term), entry["name"] ] }
    end
    conflicts = owners.group_by(&:first).select { |_, pairs| pairs.map(&:last).uniq.size > 1 }

    expect(conflicts.keys).to be_empty
  end
end
