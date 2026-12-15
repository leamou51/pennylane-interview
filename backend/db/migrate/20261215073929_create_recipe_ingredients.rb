class CreateRecipeIngredients < ActiveRecord::Migration[8.1]
  def change
    create_table :recipe_ingredients do |t|
      t.references :recipe, null: false, index: false, foreign_key: { on_delete: :cascade }
      t.integer :position, null: false
      t.text :raw_text, null: false
      t.references :ingredient, null: true, foreign_key: true

      t.check_constraint "position >= 1", name: "recipe_ingredients_position_positive"
    end

    add_index :recipe_ingredients, %i[recipe_id position], unique: true
  end
end
