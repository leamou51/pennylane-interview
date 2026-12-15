# Canonical ingredient vocabulary (design D2, D3). Loaded from
# db/data/ingredients.yml by the import; aliases are not stored.
class CreateIngredients < ActiveRecord::Migration[8.1]
  def change
    # Trigram matching for typo-tolerant ingredient search (design D6).
    enable_extension "pg_trgm"

    create_table :ingredients do |t|
      t.string :name, null: false
      t.boolean :pantry, null: false, default: false
    end

    add_index :ingredients, :name, unique: true
    # Serves both `name ILIKE '%…%'` and `:q <% name`.
    add_index :ingredients, :name, using: :gin, opclass: :gin_trgm_ops, name: "index_ingredients_on_name_trgm"
  end
end
