require "rails_helper"

RSpec.describe "Session authentication", type: :request do
  let!(:learner) { User.create!(name: "Alex", email: "auth-learner@example.test", role: "learner", password: "password123") }

  before { Rails.cache.clear }

  def csrf_token
    get "/api/session"
    response.parsed_body.fetch("csrf_token")
  end

  def sign_in(token = csrf_token, credentials = {})
    post "/api/session", params: { email: learner.email, password: "password123" }.merge(credentials),
      headers: { "X-CSRF-Token" => token }, as: :json
  end

  it "issues a protected cookie and stores an expiring server-side session" do
    sign_in(csrf_token, email: " AUTH-LEARNER@EXAMPLE.TEST ")
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.fetch("user")).to eq("id" => learner.id, "name" => "Alex", "email" => learner.email, "role" => "learner")
    expect(response.headers["Set-Cookie"]).to match(/HttpOnly/i)
    expect(response.headers["Set-Cookie"]).to match(/SameSite=Lax/i)
    expect(response.headers["Cache-Control"]).to include("no-store")
    expect(learner.authentication_sessions.sole.expires_at).to be > Time.current
    get "/api/session"
    expect(response.parsed_body.dig("user", "id")).to eq(learner.id)
  end

  it "rejects bad credentials without revealing whether the email exists" do
    token = csrf_token
    sign_in(token, password: "wrong")
    expect(response).to have_http_status(:unauthorized)
    error = response.parsed_body
    sign_in(token, email: "unknown@example.test")
    expect(response).to have_http_status(:unauthorized)
    expect(response.parsed_body).to eq(error)
    expect(AuthenticationSession.count).to eq(0)
  end

  it "rejects missing CSRF tokens and forged origins" do
    post "/api/session", params: { email: learner.email, password: "password123" }, as: :json
    expect(response).to have_http_status(:unprocessable_content)
    token = csrf_token
    post "/api/session", params: { email: learner.email, password: "password123" },
      headers: { "X-CSRF-Token" => token, "Origin" => "https://attacker.example" }, as: :json
    expect(response).to have_http_status(:unprocessable_content)
    expect(AuthenticationSession.count).to eq(0)
  end

  it "rotates the CSRF token at sign-in and revokes the session at sign-out" do
    old_token = csrf_token
    sign_in(old_token)
    new_token = response.parsed_body.fetch("csrf_token")
    cookie = cookies["_mentordesk_session"]
    delete "/api/session", headers: { "X-CSRF-Token" => old_token }, as: :json
    expect(response).to have_http_status(:unprocessable_content)
    expect(AuthenticationSession.count).to eq(1)
    delete "/api/session", headers: { "X-CSRF-Token" => new_token }, as: :json
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body["user"]).to be_nil
    expect(AuthenticationSession.count).to eq(0)
    cookies["_mentordesk_session"] = cookie
    get "/api/session"
    expect(response.parsed_body["user"]).to be_nil
  end

  it "limits repeated sign-in attempts" do
    token = csrf_token
    10.times do
      sign_in(token, password: "wrong")
      expect(response).to have_http_status(:unauthorized)
    end
    sign_in(token)
    expect(response).to have_http_status(:too_many_requests)
    expect(AuthenticationSession.count).to eq(0)
  end

  it "revokes an existing session when a different user signs in" do
    sign_in
    previous_cookie = cookies["_mentordesk_session"]
    token = response.parsed_body.fetch("csrf_token")
    mentor = User.create!(name: "Sam", email: "auth-mentor@example.test", role: "mentor", password: "password123")
    sign_in(token, email: mentor.email, role: "learner")
    expect(response.parsed_body.dig("user", "role")).to eq("mentor")
    expect(learner.authentication_sessions).to be_empty
    cookies["_mentordesk_session"] = previous_cookie
    get "/api/session"
    expect(response.parsed_body["user"]).to be_nil
  end

  it "rejects expired sessions" do
    sign_in
    learner.authentication_sessions.sole.update!(expires_at: 1.minute.ago)
    get "/api/session"
    expect(response.parsed_body["user"]).to be_nil
    get "/api/learner/dashboard"
    expect(response).to have_http_status(:unauthorized)
  end
end
