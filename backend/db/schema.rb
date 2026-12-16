# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_12_16_142000) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"
  enable_extension "pg_trgm"

  create_table "ingredients", force: :cascade do |t|
    t.string "name", null: false
    t.boolean "pantry", default: false, null: false
    t.string "aliases", default: [], null: false, array: true
    t.index ["name"], name: "index_ingredients_on_name", unique: true
    t.index ["name"], name: "index_ingredients_on_name_trgm", opclass: :gin_trgm_ops, using: :gin
  end

  create_table "recipe_ingredients", force: :cascade do |t|
    t.bigint "recipe_id", null: false
    t.integer "position", null: false
    t.text "raw_text", null: false
    t.bigint "ingredient_id"
    t.index ["ingredient_id"], name: "index_recipe_ingredients_on_ingredient_id"
    t.index ["recipe_id", "position"], name: "index_recipe_ingredients_on_recipe_id_and_position", unique: true
    t.check_constraint "\"position\" >= 1", name: "recipe_ingredients_position_positive"
  end

  create_table "recipes", force: :cascade do |t|
    t.string "title", null: false
    t.integer "prep_time", null: false
    t.integer "cook_time", null: false
    t.integer "total_time"
    t.decimal "rating", precision: 3, scale: 2, null: false
    t.string "raw_category"
    t.string "author"
    t.string "image_url"
  end

  add_foreign_key "recipe_ingredients", "ingredients"
  add_foreign_key "recipe_ingredients", "recipes", on_delete: :cascade
end
