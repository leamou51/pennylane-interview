module Api
  # Lets the front end (and deployment checks) confirm that the API is reachable
  # and connected to the database.
  class HealthController < ApplicationController
    def show
      ActiveRecord::Base.connection.select_value("SELECT 1")
      render json: { status: "ok" }
    end
  end
end
