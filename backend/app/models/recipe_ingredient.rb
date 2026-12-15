class RecipeIngredient < ApplicationRecord
  belongs_to :recipe
  belongs_to :ingredient, optional: true

  validates :position, numericality: { only_integer: true, greater_than_or_equal_to: 1 },
                       uniqueness: { scope: :recipe_id }
  validates :raw_text, presence: true
end
