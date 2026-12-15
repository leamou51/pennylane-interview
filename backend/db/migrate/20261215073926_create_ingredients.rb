class CreateIngredients < ActiveRecord::Migration[8.1]
  def change
    enable_extension "pg_trgm"

    create_table :ingredients do |t|
      t.string :name, null: false
      t.boolean :pantry, null: false, default: false
    end

    add_index :ingredients, :name, unique: true
    add_index :ingredients, :name, using: :gin, opclass: :gin_trgm_ops, name: "index_ingredients_on_name_trgm"
  end
end
