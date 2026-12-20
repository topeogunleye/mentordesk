require "rails_helper"

RSpec.describe "GET /api/health", type: :request do
  it "reports a reachable API and database" do
    get "/api/health"

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to eq("api" => "online", "database" => "connected")
    expect(response.headers["Cache-Control"]).to include("no-store")
  end

  it "reports database failure without exposing the underlying error" do
    allow(ApplicationRecord.connection_pool).to receive(:with_connection)
      .and_raise(ActiveRecord::ConnectionNotEstablished, "private connection details")

    get "/api/health"

    expect(response).to have_http_status(:service_unavailable)
    expect(response.parsed_body).to eq("api" => "online", "database" => "unavailable")
    expect(response.body).not_to include("private connection details")
  end
end
