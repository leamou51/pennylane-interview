class CreateRecipes < ActiveRecord::Migration[8.1]
  def change
    create_table :recipes do |t|
      t.string :title, null: false
      t.integer :prep_time, null: false
      t.integer :cook_time, null: false
      t.integer :total_time
      t.decimal :rating, precision: 3, scale: 2, null: false
      t.string :raw_category
      t.string :author
      t.string :image_url
    end
  end
end
