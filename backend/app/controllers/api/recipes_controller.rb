module Api
  class RecipesController < ApplicationController
    def index
      result = RecipeSuggestions.call(ingredient_ids:, pantry: pantry?, page:)

      render json: {
        recipes: result.recipes.map { |recipe| recipe_card(recipe, result.missing_names.fetch(recipe.id, [])) },
        counts: result.counts,
        total: result.total,
        page: result.page
      }
    end

    private

    def ingredient_ids
      Array(params[:ingredient_ids]).filter_map { |id| Integer(id, exception: false) }.uniq
    end

    def pantry?
      ActiveModel::Type::Boolean.new.cast(params.fetch(:pantry, true))
    end

    def page
      [ params[:page].to_i, 1 ].max
    end

    def recipe_card(recipe, missing)
      {
        id: recipe.id,
        title: recipe.title,
        image_url: recipe.image_url,
        rating: recipe.rating.to_f,
        total_time: recipe.total_time,
        raw_category: recipe.raw_category,
        missing_count: recipe.missing_count,
        missing:,
        other_count: recipe.other_count
      }
    end
  end
end
