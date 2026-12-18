class FrontendController < ApplicationController
  INDEX = Rails.root.join("app/views/frontend/index.html")

  def index
    return head :not_found unless INDEX.exist?

    response.headers["Cache-Control"] = "no-cache"
    send_file INDEX, type: "text/html", disposition: "inline"
  end
end
