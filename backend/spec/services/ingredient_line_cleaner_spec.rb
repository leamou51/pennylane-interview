require "rails_helper"

RSpec.describe IngredientLineCleaner do
  {
    "1 (.25 ounce) package active dry yeast" => "active dry yeast",
    "2 (.25 ounce) packages active dry yeast" => "active dry yeast",
    "2 ¼ teaspoons active dry yeast" => "active dry yeast",
    "1 cup shredded Cheddar cheese" => "cheddar cheese",
    "2 cups shredded sharp Cheddar cheese" => "cheddar cheese",
    "1 (14.5 ounce) can diced tomatoes" => "tomato",
    "2 tomatoes, chopped" => "tomato",
    "1 pint grape tomatoes, halved" => "grape tomato",
    "4 skinless, boneless chicken breast halves" => "chicken breast",
    "4 boneless, skinless chicken breasts" => "chicken breast",
    "¼ teaspoon red pepper flakes" => "red pepper flake",
    "¼ teaspoon crushed red pepper flakes" => "red pepper flake",
    "1 pinch red pepper flakes, or to taste" => "red pepper flake",
    "1 teaspoon dried basil" => "dried basil",
    "1 cup chopped fresh basil" => "fresh basil",
    "3 cloves garlic, minced" => "garlic",
    "¼ teaspoon ground cloves" => "ground clove",
    "2 bay leaves" => "bay leaf",
    "1 cup pitted kalamata olives" => "kalamata olive",
    "½ cup molasses" => "molasses",
    "1 pound fresh asparagus, trimmed" => "fresh asparagus",
    "2 ½ cups all-purpose flour" => "all purpose flour",
    "¼ cup confectioners' sugar for dusting" => "confectioner sugar",
    "vegetable oil for frying" => "vegetable oil",
    "½ cup butter or margarine" => "butter",
    "1 (12 fluid ounce) can or bottle beer" => "beer",
    "2 extra-large eggs" => "egg",
    "2 tablespoons extra-virgin olive oil" => "extra virgin olive oil",
    "salt and ground black pepper to taste" => "salt and ground black pepper",
    "2 cups warm water (110 degrees F/45 degrees C)" => "water",
    "1 (10 ounce) can diced tomatoes with green chile peppers (such as RO*TEL®)" => "tomato with green chile pepper",
    "1 (16 ounce) package Jimmy Dean® Premium Pork Regular Sausage" => "jimmy dean premium pork regular sausage",
    "1 jalapeño pepper, seeded, finely chopped" => "jalapeno pepper",
    "½ cup shredded Gruyère cheese" => "gruyere cheese",
    "1 cinnamon stick" => "cinnamon stick",
    "4 slices bacon" => "bacon"
  }.each do |line, name|
    it "cleans #{line.inspect} into #{name.inspect}" do
      expect(described_class.call(line)).to eq(name)
    end
  end

  it "returns nil when nothing is left" do
    expect(described_class.call("For Garnish:")).to be_nil
  end

  describe ".singularize" do
    it "keeps words that are not plurals" do
      expect(%w[asparagus molasses hummus swiss kalamata].map { |word| described_class.singularize(word) })
        .to eq(%w[asparagus molasses hummus swiss kalamata])
    end

    it "handles irregular plurals" do
      expect(%w[leaves olives cloves tomatoes cherries].map { |word| described_class.singularize(word) })
        .to eq(%w[leaf olive clove tomato cherry])
    end
  end
end
