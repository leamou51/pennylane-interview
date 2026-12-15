# Recipes imported from db/data/recipes-en.json.gz (design D2).
class CreateRecipes < ActiveRecord::Migration[8.1]
  def change
    create_table :recipes do |t|
      t.string :title, null: false
      # Minutes, as in the dataset: a single 0 can be genuine (no-cook recipe).
      t.integer :prep_time, null: false
      t.integer :cook_time, null: false
      # prep_time + cook_time, or NULL (unknown) when both are 0.
      t.integer :total_time
      t.decimal :rating, precision: 3, scale: 2, null: false
      # Dataset category as provided; NULL when empty.
      t.string :raw_category
      t.string :author
      t.string :image_url
    end
  end
end
