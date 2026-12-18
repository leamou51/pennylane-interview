require "rails_helper"

RSpec.describe "Front end", type: :request do
  let(:index) { Rails.root.join("tmp/frontend_spec_index.html") }

  before do
    index.write("<!doctype html><title>It's dinner time!</title>")
    stub_const("FrontendController::INDEX", index)
  end

  after { index.delete if index.exist? }

  it "serves the front end at the root, without caching" do
    get "/"

    expect(response).to have_http_status(:ok)
    expect(response.media_type).to eq("text/html")
    expect(response.body).to include("It's dinner time!")
    expect(response.headers["Cache-Control"]).to eq("no-cache")
  end

  it "serves the front end for any other page" do
    get "/recipes/42"

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("It's dinner time!")
  end

  it "leaves unknown API paths and files as not found" do
    get "/api/unknown"
    expect(response).to have_http_status(:not_found)

    get "/assets/missing.js"
    expect(response).to have_http_status(:not_found)
  end

  it "answers not found when the front end is not built" do
    index.delete

    get "/"

    expect(response).to have_http_status(:not_found)
  end
end
