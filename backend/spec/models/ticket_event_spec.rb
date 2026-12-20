require "rails_helper"

RSpec.describe TicketEvent, type: :model do
  it "records a ticket event with an actor and structured details" do
    learner = User.create!(
      name: "Learner", email: "event-learner@example.test", role: "learner", password: "test-password"
    )
    ticket = Ticket.create!(
      learner: learner, title: "Request", description: "A problem",
      expected_behavior: "Works", actual_behavior: "Fails", reproduction_steps: "Run it",
      category: "Git"
    )

    event = described_class.create!(ticket: ticket, actor: learner, event_type: "created", details: { status: "open" })

    expect(event.reload.actor).to eq(learner)
    expect(event.details).to eq("status" => "open")
    expect(described_class.new(ticket: ticket, actor: learner, event_type: "unrecognized")).not_to be_valid
  end
end
