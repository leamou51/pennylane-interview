require "rails_helper"

RSpec.describe IngredientLinker do
  describe "with a small vocabulary" do
    subject(:linker) do
      described_class.from_terms(
        "garlic" => :garlic,
        "cream cheese" => :cream_cheese,
        "cheese" => :cheese,
        "yeast" => :yeast,
        "active dry yeast" => :yeast,
        "green onion" => :green_onion,
        "scallion" => :green_onion,
        "tomato" => :tomato,
        "egg" => :egg,
        "bay leaf" => :bay_leaf,
        "salt" => :salt,
        "black pepper" => :black_pepper,
        "pepper" => :black_pepper
      )
    end

    {
      "3 cloves garlic, minced" => :garlic,
      "1 (8 ounce) package cream cheese, softened" => :cream_cheese,
      "1 cup shredded Cheddar cheese" => :cheese,
      "1 (.25 ounce) package active dry yeast" => :yeast,
      "4 scallions, thinly sliced" => :green_onion,
      "1 (14 ounce) can diced tomatoes" => :tomato,
      "2 bay leaves" => :bay_leaf,
      "1 pinch of something rare" => nil,
      "1 eggplant, peeled and cubed" => nil
    }.each do |line, ingredient|
      it "links #{line.inspect} to #{ingredient.inspect}" do
        expect(linker.call(line)).to eq(ingredient)
      end
    end

    it "keeps the leftmost term when two terms have the same length" do
      expect(linker.call("salt and pepper to taste")).to eq(:salt)
    end
  end

  it "rejects a term already linked to another ingredient" do
    expect { described_class.from_terms("tomato" => :tomato, "tomatoes" => :cherry_tomato) }.to raise_error(ArgumentError)
  end

  describe "with the vocabulary file" do
    subject(:linker) do
      terms = YAML.load_file(Rails.root.join("db/data/ingredients.yml")).flat_map do |entry|
        [ entry["name"], *entry.fetch("aliases", []) ].map { |term| [ term, entry["name"] ] }
      end
      described_class.from_terms(terms)
    end

    {
      "3 cloves garlic, minced" => "garlic",
      "1 (8 ounce) package cream cheese, softened" => "cream cheese",
      "1 (.25 ounce) package active dry yeast" => "yeast",
      "1 (14 ounce) can diced tomatoes" => "tomato",
      "1 pint cherry tomatoes, halved" => "tomato",
      "2 bay leaves" => "bay leaf",
      "1 teaspoon dried basil leaves" => "dried basil",
      "1 eggplant, peeled and cubed" => "eggplant",
      "4 toothpicks" => nil
    }.each do |line, ingredient|
      it "links #{line.inspect} to #{ingredient.inspect}" do
        expect(linker.call(line)).to eq(ingredient)
      end
    end
  end
end
