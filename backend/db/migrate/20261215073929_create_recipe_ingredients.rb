# One row per raw ingredient line of a recipe (design D2).
class CreateRecipeIngredients < ActiveRecord::Migration[8.1]
  def change
    create_table :recipe_ingredients do |t|
      # No index of its own: the unique (recipe_id, position) index below has it as a prefix.
      t.references :recipe, null: false, index: false, foreign_key: { on_delete: :cascade }
      # Rank of the line in the dataset's ingredients array, starting at 1.
      t.integer :position, null: false
      # The line exactly as in the dataset.
      t.text :raw_text, null: false
      # NULL when no vocabulary name or alias matches the line.
      t.references :ingredient, null: true, foreign_key: true

      t.check_constraint "position >= 1", name: "recipe_ingredients_position_positive"
    end

    add_index :recipe_ingredients, %i[recipe_id position], unique: true
  end
end
