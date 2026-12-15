namespace :recipes do
  desc "Import the recipes dataset and link each ingredient line to the vocabulary (idempotent)"
  task import: :environment do
    started = Time.current
    result = RecipeImporter.from_files(
      dataset_path: Rails.root.join("db/data/recipes-en.json.gz"),
      vocabulary_path: Rails.root.join("db/data/ingredients.yml")
    ).call

    puts format(
      "Imported %d recipes and %d ingredient lines (%d linked) in %.1fs",
      result.recipe_count, result.line_count, result.linked_line_count, Time.current - started
    )
    puts result.coverage_report(50)
  end
end
