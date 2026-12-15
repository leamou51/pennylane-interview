module Api
  class IngredientsController < ApplicationController
    def index
      ingredients = IngredientSearch.call(params[:q])
      render json: ingredients.map { |ingredient| { id: ingredient.id, name: ingredient.name } }
    end
  end
end
