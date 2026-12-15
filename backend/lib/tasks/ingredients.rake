require "csv"
require "zlib"

namespace :ingredients do
  desc "Write the cleaned ingredient names, sorted by frequency, to a CSV (OUTPUT=path, default tmp/ingredient_candidates.csv)"
  task candidates: :environment do
    dataset = Rails.root.join("db/data/recipes-en.json.gz")
    output = ENV.fetch("OUTPUT", Rails.root.join("tmp/ingredient_candidates.csv").to_s)

    recipes = JSON.parse(Zlib::GzipReader.open(dataset, &:read))
    result = IngredientCandidates.from_lines(recipes.flat_map { |recipe| recipe["ingredients"] })

    cumulative = 0
    CSV.open(output, "w") do |csv|
      csv << %w[rank name count share cumulative_share examples]
      result.candidates.each.with_index(1) do |candidate, rank|
        cumulative += candidate.count
        csv << [
          rank,
          candidate.name,
          candidate.count,
          format("%.2f%%", 100.0 * candidate.count / result.line_count),
          format("%.2f%%", 100.0 * cumulative / result.line_count),
          candidate.examples.join(" | ")
        ]
      end
    end

    puts "#{result.line_count} lines, #{result.candidates.size} distinct names written to #{output}"
    [ 500, 1000 ].each do |top|
      puts format("Top %d names cover %.1f%% of lines", top, 100 * result.coverage(top))
    end
  end
end
