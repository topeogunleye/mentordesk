require "rails_helper"

RSpec.describe "Ticket workflow", type: :request do
  let!(:learner) { create_user("learner", "learner") }
  let!(:other_learner) { create_user("other-learner", "learner") }
  let!(:mentor) { create_user("mentor", "mentor") }
  let!(:other_mentor) { create_user("other-mentor", "mentor") }
  let(:attributes) do
    { title: "A React bug", description: "The count is stale", reproduction_steps: "Click the button",
      expected_behavior: "Count increases", actual_behavior: "Count is unchanged", category: "React", priority: "high" }
  end

  before { Rails.cache.clear }

  def create_user(name, role)
    User.create!(name: name, email: "workflow-#{name}@example.test", role: role, password: "password123")
  end

  def sign_in(user)
    get "/api/session"
    token = response.parsed_body.fetch("csrf_token")
    post "/api/session", params: { email: user.email, password: "password123" },
      headers: { "X-CSRF-Token" => token }, as: :json
    expect(response).to have_http_status(:ok)
    @csrf_token = response.parsed_body.fetch("csrf_token")
  end

  def submit_ticket(**overrides)
    post "/api/tickets", params: { ticket: attributes.merge(overrides) },
      headers: { "X-CSRF-Token" => @csrf_token }, as: :json
  end

  def transition(ticket, action, **params)
    post "/api/tickets/#{ticket.id}/#{action}", params: params, headers: { "X-CSRF-Token" => @csrf_token }, as: :json
  end

  it "creates an open ticket for the authenticated learner and ignores injected ownership and status" do
    sign_in(learner)
    expect {
      submit_ticket(learner_id: other_learner.id, mentor_id: mentor.id, status: "resolved", resolution: "Injected")
    }.to change(Ticket, :count).by(1).and change(TicketEvent, :count).by(1)
    expect(response).to have_http_status(:created)
    ticket = Ticket.find(response.parsed_body.dig("ticket", "id"))
    expect(ticket).to have_attributes(learner: learner, mentor: nil, status: "open", resolution: nil)
    expect(ticket.ticket_events.sole).to have_attributes(actor: learner, event_type: "created")
    expect(response.parsed_body.dig("ticket", "learner")).to eq("id" => learner.id, "name" => learner.name)
    expect(response.parsed_body.dig("ticket", "mentor")).to be_nil
  end

  it "rejects invalid and malformed submissions without creating events" do
    sign_in(learner)
    expect { submit_ticket(title: " ", priority: "invalid") }.not_to change(Ticket, :count)
    expect(response).to have_http_status(:unprocessable_content)
    expect(response.parsed_body["error"]).to include("Title")
    expect { post "/api/tickets", params: { ticket: "bad" }, headers: { "X-CSRF-Token" => @csrf_token }, as: :json }
      .not_to change(TicketEvent, :count)
    expect(response).to have_http_status(:bad_request)
  end

  it "requires authentication and CSRF tokens for mutations" do
    get "/api/session"
    token = response.parsed_body.fetch("csrf_token")
    post "/api/tickets", params: { ticket: attributes }, headers: { "X-CSRF-Token" => token }, as: :json
    expect(response).to have_http_status(:unauthorized)
    sign_in(learner)
    post "/api/tickets", params: { ticket: attributes }, as: :json
    expect(response).to have_http_status(:unprocessable_content)
  end

  it "enforces roles for creation and transitions" do
    ticket = learner.submitted_tickets.create!(attributes)
    sign_in(mentor)
    submit_ticket
    expect(response).to have_http_status(:forbidden)
    sign_in(learner)
    transition(ticket, "claim")
    expect(response).to have_http_status(:forbidden)
    transition(ticket, "resolve", resolution: "A fix")
    expect(response).to have_http_status(:forbidden)
    expect(ticket.reload.status).to eq("open")
    expect(ticket.ticket_events).to be_empty
  end

  it "restricts detail access to the owning learner, queue mentors and the assigned mentor" do
    ticket = learner.submitted_tickets.create!(attributes)
    sign_in(other_learner)
    get "/api/tickets/#{ticket.id}"
    expect(response).to have_http_status(:not_found)
    sign_in(mentor)
    get "/api/tickets/#{ticket.id}"
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.dig("ticket", "reproduction_steps")).to eq(attributes[:reproduction_steps])
    transition(ticket, "claim")
    expect(response).to have_http_status(:ok)
    sign_in(other_mentor)
    get "/api/tickets/#{ticket.id}"
    expect(response).to have_http_status(:not_found)
    sign_in(learner)
    get "/api/tickets/#{ticket.id}"
    expect(response.parsed_body.dig("ticket", "mentor", "name")).to eq(mentor.name)
  end

  it "allows only one mentor to claim a ticket" do
    ticket = learner.submitted_tickets.create!(attributes)
    sign_in(mentor)
    transition(ticket, "claim")
    expect(response).to have_http_status(:ok)
    expect(ticket.reload).to have_attributes(status: "in_progress", mentor: mentor)
    sign_in(other_mentor)
    expect { transition(ticket, "claim") }.not_to change(TicketEvent, :count)
    expect(response).to have_http_status(:conflict)
    expect(ticket.reload.mentor).to eq(mentor)
    expect(ticket.ticket_events.sole).to have_attributes(actor: mentor, event_type: "claimed")
  end

  it "requires the assigned mentor and a nonblank resolution and preserves the recorded history" do
    ticket = learner.submitted_tickets.create!(attributes)
    sign_in(mentor)
    transition(ticket, "resolve", resolution: "A fix")
    expect(response).to have_http_status(:conflict)
    transition(ticket, "claim")
    expect(response).to have_http_status(:ok)
    sign_in(other_mentor)
    transition(ticket, "resolve", resolution: "Not mine")
    expect(response).to have_http_status(:forbidden)
    sign_in(mentor)
    expect { transition(ticket, "resolve", resolution: " ") }.not_to change(TicketEvent, :count)
    expect(response).to have_http_status(:unprocessable_content)
    expect(ticket.reload.status).to eq("in_progress")
    expect { transition(ticket, "resolve", resolution: "Use functional state updates") }.to change(TicketEvent, :count).by(1)
    expect(response).to have_http_status(:ok)
    expect(ticket.reload).to have_attributes(status: "resolved", resolution: "Use functional state updates")
    expect { transition(ticket, "resolve", resolution: "Overwrite") }.not_to change(TicketEvent, :count)
    expect(response).to have_http_status(:conflict)
    expect(ticket.ticket_events.order(:id).pluck(:event_type)).to eq(%w[claimed resolved])
    sign_in(learner)
    get "/api/tickets/#{ticket.id}"
    expect(response.parsed_body.dig("ticket", "resolution")).to eq("Use functional state updates")
  end

  it "preserves the chronological actor-labelled history across reopen and reassignment" do
    sign_in(learner)
    submit_ticket
    ticket = Ticket.find(response.parsed_body.dig("ticket", "id"))
    expect(response.parsed_body.dig("ticket", "events").pluck("event_type")).to eq([ "created" ])
    sign_in(mentor)
    transition(ticket, "claim")
    transition(ticket, "resolve", resolution: "Use functional updates.")
    sign_in(learner)
    transition(ticket, "reopen", reason: "The issue still occurs after refreshing.")
    expect(response).to have_http_status(:ok)
    expect(ticket.reload).to have_attributes(status: "open", mentor: nil, resolution: nil)
    events = response.parsed_body.dig("ticket", "events")
    expect(events.pluck("event_type")).to eq(%w[created claimed resolved reopened])
    expect(events.pluck("created_at")).to eq(events.pluck("created_at").sort)
    expect(events.pluck("actor").pluck("id")).to eq([ learner.id, mentor.id, mentor.id, learner.id ])
    expect(events.first.fetch("actor")).to eq("id" => learner.id, "name" => learner.name, "role" => learner.role)
    expect(events[2].dig("details", "resolution")).to eq("Use functional updates.")
    expect(events.last.fetch("details")).to include("from" => "resolved", "status" => "open",
      "reason" => "The issue still occurs after refreshing.", "previous_resolution" => "Use functional updates.")
    sign_in(other_mentor)
    transition(ticket, "claim")
    expect(response).to have_http_status(:ok)
    expect(ticket.reload.mentor).to eq(other_mentor)
    sign_in(mentor)
    get "/api/tickets/#{ticket.id}"
    expect(response).to have_http_status(:not_found)
    sign_in(learner)
    get "/api/tickets/#{ticket.id}"
    expect(response.parsed_body.dig("ticket", "events").pluck("event_type")).to eq(%w[created claimed resolved reopened claimed])
  end

  it "allows the assigned mentor to reopen a resolved ticket" do
    ticket = learner.submitted_tickets.create!(attributes)
    ticket.claim!(mentor)
    ticket.resolve!(mentor, "Previous resolution")
    sign_in(mentor)
    transition(ticket, "reopen", reason: "  Requires a follow-up.  ")
    expect(response).to have_http_status(:ok)
    expect(ticket.reload).to have_attributes(status: "open", mentor: nil, resolution: nil)
    event = ticket.ticket_events.order(:id).last
    expect(event).to have_attributes(actor: mentor, event_type: "reopened")
    expect(event.details).to include("reason" => "Requires a follow-up.", "previous_mentor_id" => mentor.id)
  end

  it "rejects unauthorized reopening and preserves the current assignment and event history" do
    ticket = learner.submitted_tickets.create!(attributes)
    ticket.claim!(mentor)
    ticket.resolve!(mentor, "Previous resolution")
    [ other_learner, other_mentor ].each do |user|
      sign_in(user)
      expect { transition(ticket, "reopen", reason: "Unauthorized") }.not_to change(TicketEvent, :count)
      expect(response).to have_http_status(:forbidden)
    end
    expect(ticket.reload).to have_attributes(status: "resolved", mentor: mentor, resolution: "Previous resolution")
  end

  it "rejects reopening in invalid states, with a blank reason, or with an invalid CSRF token" do
    ticket = learner.submitted_tickets.create!(attributes)
    sign_in(learner)
    expect { transition(ticket, "reopen", reason: "Too early") }.not_to change(TicketEvent, :count)
    expect(response).to have_http_status(:conflict)
    ticket.claim!(mentor)
    expect { transition(ticket, "reopen", reason: "Too early") }.not_to change(TicketEvent, :count)
    expect(response).to have_http_status(:conflict)
    ticket.resolve!(mentor, "Previous resolution")
    [ nil, "   ", { invalid: "reason" } ].each do |reason|
      expect { transition(ticket, "reopen", reason: reason) }.not_to change(TicketEvent, :count)
      expect(response).to have_http_status(:unprocessable_content)
    end
    expect {
      post "/api/tickets/#{ticket.id}/reopen", params: { reason: "Missing token" }, as: :json
    }.not_to change(TicketEvent, :count)
    expect(response).to have_http_status(:unprocessable_content)
    expect(ticket.reload.status).to eq("resolved")
    transition(ticket, "reopen", reason: "Follow-up required")
    expect(response).to have_http_status(:ok)
    expect { transition(ticket, "reopen", reason: "Repeat") }.not_to change(TicketEvent, :count)
    expect(response).to have_http_status(:conflict)
  end
end
