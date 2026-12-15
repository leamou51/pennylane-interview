module Api
  class IngredientsController < ApplicationController
    def index
      ingredients = Ingredient.search(params[:q])
      render json: ingredients.map { |ingredient| { id: ingredient.id, name: ingredient.name } }
    end
  end
end
