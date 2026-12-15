class Ingredient < ApplicationRecord
  has_many :recipe_ingredients, dependent: :restrict_with_exception

  validates :name, presence: true, uniqueness: true
  validates :pantry, inclusion: { in: [ true, false ] }
end
