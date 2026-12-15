require "rails_helper"

RSpec.describe IngredientText do
  describe ".normalize" do
    it "lowercases, drops digits and punctuation, and singularizes every word" do
      expect(described_class.normalize("2 Bay Leaves, crumbled")).to eq(%w[bay leaf crumbled])
    end

    it "splits hyphenated words and transliterates accents" do
      expect(described_class.normalize("1 jalapeño, all-purpose")).to eq(%w[jalapeno all purpose])
    end

    it "drops a possessive 's instead of leaving a lone s" do
      expect(described_class.normalize("1 package devil's food cake mix, Frank’s RedHot")).to eq(%w[package devil food cake mix frank redhot])
    end

    it "keeps other apostrophes as word separators" do
      expect(described_class.normalize("za'atar")).to eq(%w[za atar])
    end
  end

  describe ".singularize" do
    it "keeps words that are not plurals" do
      expect(%w[asparagus molasses hummus swiss kalamata].map { |word| described_class.singularize(word) })
        .to eq(%w[asparagus molasses hummus swiss kalamata])
    end

    it "corrects the plurals the Rails inflector gets wrong" do
      expect(%w[leaves olives cloves chilies preserves tomatoes cherries].map { |word| described_class.singularize(word) })
        .to eq(%w[leaf olive clove chili preserve tomato cherry])
    end
  end
end
