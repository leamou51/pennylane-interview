require "rails_helper"

RSpec.describe IngredientCandidates do
  let(:lines) do
    [
      "1 teaspoon salt",
      "½ teaspoon salt",
      "1 teaspoon salt",
      "salt to taste",
      "3 cloves garlic, minced",
      "2 cloves garlic, minced",
      "1 cup shredded Cheddar cheese",
      "For Garnish:"
    ]
  end

  subject(:result) { described_class.from_lines(lines) }

  it "sorts cleaned names by decreasing frequency" do
    expect(result.candidates.map { |candidate| [ candidate.name, candidate.count ] }).to eq([ [ "salt", 4 ], [ "garlic", 2 ], [ "cheddar cheese", 1 ] ])
  end

  it "keeps up to three raw lines as examples, most frequent first" do
    expect(result.candidates.first.examples).to eq([ "1 teaspoon salt", "salt to taste", "½ teaspoon salt" ])
  end

  it "counts every line, including those that yield no name" do
    expect(result.line_count).to eq(8)
  end

  it "computes the share of lines covered by the most frequent names" do
    expect(result.coverage(2)).to eq(6.0 / 8)
  end
end
