class Recipe < ApplicationRecord
  has_many :recipe_ingredients, -> { order(:position) }, dependent: :delete_all, inverse_of: :recipe
  has_many :ingredients, through: :recipe_ingredients

  validates :title, presence: true
  validates :prep_time, :cook_time, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validates :total_time, numericality: { only_integer: true, greater_than_or_equal_to: 0 }, allow_nil: true
  validates :rating, numericality: { greater_than_or_equal_to: 0, less_than_or_equal_to: 5 }
end
