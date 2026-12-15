module Api
  class RecipesController < ApplicationController
    def index
      result = RecipeSuggestions.call(ingredient_ids:, pantry: pantry?, page:)

      render json: {
        recipes: result.recipes.map { |recipe| recipe_card(recipe) },
        counts: result.counts,
        total: result.total,
        page: result.page
      }
    end

    def show
      recipe = Recipe.find_by(id: params[:id])
      return render(json: { error: "Recipe not found" }, status: :not_found) unless recipe

      availability = RecipeAvailability.call(recipe, ingredient_ids:, pantry: pantry?)
      render json: {
        id: recipe.id,
        title: recipe.title,
        image_url: recipe.image_url,
        rating: recipe.rating.to_f,
        raw_category: recipe.raw_category,
        author: recipe.author,
        prep_time: recipe.prep_time,
        cook_time: recipe.cook_time,
        total_time: recipe.total_time,
        ingredients: availability.lines.map { |line| { text: line.text, status: line.status } },
        have_count: availability.have_count,
        known_count: availability.known_count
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

    def recipe_card(recipe)
      {
        id: recipe.id,
        title: recipe.title,
        image_url: recipe.image_url,
        rating: recipe.rating.to_f,
        total_time: recipe.total_time,
        raw_category: recipe.raw_category,
        missing_count: recipe.missing_count,
        missing: recipe.missing_names,
        other_count: recipe.other_count
      }
    end
  end
end
