class AddAliasesToIngredients < ActiveRecord::Migration[8.1]
  def change
    add_column :ingredients, :aliases, :string, array: true, null: false, default: []
  end
end
