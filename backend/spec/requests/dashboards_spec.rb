require "rails_helper"

RSpec.describe "Dashboard authorization", type: :request do
  let!(:existing_open_ids) { Ticket.where(status: "open").pluck(:id) }
  let!(:learner) { create_user("learner", "learner") }
  let!(:other_learner) { create_user("other-learner", "learner") }
  let!(:mentor) { create_user("mentor", "mentor") }
  let!(:other_mentor) { create_user("other-mentor", "mentor") }
  let!(:own_ticket) { create_ticket(learner, "My open ticket") }
  let!(:other_ticket) { create_ticket(other_learner, "Other learner ticket") }
  let!(:assigned_ticket) { create_ticket(other_learner, "My assigned ticket", mentor: mentor, status: "in_progress") }
  let!(:private_ticket) { create_ticket(learner, "Another mentor ticket", mentor: other_mentor, status: "in_progress") }

  before { Rails.cache.clear }

  def create_user(name, role)
    User.create!(name: name, email: "dashboard-#{name}@example.test", role: role, password: "password123")
  end

  def create_ticket(user, title, **attributes)
    Ticket.create!(learner: user, title: title, description: "Bug report", expected_behavior: "Works",
      actual_behavior: "Fails", reproduction_steps: "Run the application", category: "React", **attributes)
  end

  def sign_in(user)
    get "/api/session"
    token = response.parsed_body.fetch("csrf_token")
    post "/api/session", params: { email: user.email, password: "password123" },
      headers: { "X-CSRF-Token" => token }, as: :json
    expect(response).to have_http_status(:ok)
  end

  it "rejects unauthenticated access to either dashboard" do
    get "/api/learner/dashboard"
    expect(response).to have_http_status(:unauthorized)
    get "/api/mentor/dashboard"
    expect(response).to have_http_status(:unauthorized)
  end

  it "limits learners to their own tickets and denies mentor access" do
    sign_in(learner)
    get "/api/learner/dashboard", params: { learner_id: other_learner.id }
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.fetch("tickets").pluck("id")).to match_array([ own_ticket.id, private_ticket.id ])
    get "/api/mentor/dashboard"
    expect(response).to have_http_status(:forbidden)
  end

  it "limits mentors to the open queue and their own assignments" do
    sign_in(mentor)
    get "/api/mentor/dashboard", params: { mentor_id: other_mentor.id }
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.fetch("tickets").pluck("id")).to match_array(existing_open_ids + [ own_ticket.id, other_ticket.id, assigned_ticket.id ])
    get "/api/learner/dashboard"
    expect(response).to have_http_status(:forbidden)
  end
end
