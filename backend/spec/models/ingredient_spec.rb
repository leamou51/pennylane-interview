require "rails_helper"

RSpec.describe Ingredient, type: :model do
  it "is valid with a name and is not a pantry basic by default" do
    ingredient = described_class.create!(name: "garlic")

    expect(ingredient.pantry).to be(false)
  end

  it "requires a name" do
    expect(described_class.new(name: "")).not_to be_valid
  end

  it "rejects a duplicate name" do
    described_class.create!(name: "garlic")
    duplicate = described_class.new(name: "garlic")

    expect(duplicate).not_to be_valid
    expect(duplicate.errors[:name]).to include("has already been taken")
  end

  it "enforces name uniqueness in the database" do
    described_class.create!(name: "garlic")

    expect { described_class.insert_all!([ { name: "garlic" } ]) }.to raise_error(ActiveRecord::RecordNotUnique)
  end
end
