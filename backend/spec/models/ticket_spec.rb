require "rails_helper"

RSpec.describe Ticket, type: :model do
  let(:learner) do
    User.create!(name: "Learner", email: "ticket-learner@example.test", role: "learner", password: "test-password")
  end
  let(:mentor) do
    User.create!(name: "Mentor", email: "ticket-mentor@example.test", role: "mentor", password: "test-password")
  end
  let(:attributes) do
    {
      learner: learner, title: "React counter", description: "State update issue",
      expected_behavior: "Two increments", actual_behavior: "One increment",
      reproduction_steps: "Click increment twice", category: "React", priority: "normal"
    }
  end

  it "defaults to an unassigned open ticket" do
    ticket = described_class.create!(attributes)
    expect(ticket.status).to eq("open")
    expect(ticket.mentor).to be_nil
    expect(ticket.lock_version).to eq(0)
  end

  it "requires an assigned mentor for active or resolved work" do
    ticket = described_class.new(attributes.merge(status: "in_progress"))
    expect(ticket).not_to be_valid
    expect(ticket.errors[:mentor]).to be_present
  end

  it "requires a nonempty resolution on resolved tickets" do
    ticket = described_class.new(attributes.merge(status: "resolved", mentor: mentor, resolution: " "))
    expect(ticket).not_to be_valid
    expect(ticket.errors[:resolution]).to be_present

    ticket.resolution = "Use functional state updates."
    expect(ticket).to be_valid
  end

  it "rejects an invalid participant role" do
    ticket = described_class.new(attributes.merge(learner: mentor))
    expect(ticket).not_to be_valid
    expect(ticket.errors[:learner]).to be_present
  end

  it "enforces the lifecycle constraint even when model validations are bypassed" do
    ticket = described_class.create!(attributes)
    expect {
      described_class.transaction(requires_new: true) { ticket.update_columns(status: "resolved") }
    }.to raise_error(ActiveRecord::StatementInvalid)
  end

  it "rejects a nonexistent mentor through the foreign key" do
    ticket = described_class.create!(attributes)
    expect {
      described_class.transaction(requires_new: true) do
        ticket.update_columns(status: "in_progress", mentor_id: -1)
      end
    }.to raise_error(ActiveRecord::InvalidForeignKey)
  end

  it "rolls back a claim if writing its audit event fails" do
    ticket = described_class.create!(attributes)
    writer = double("event writer")
    allow(ticket).to receive(:ticket_events).and_return(writer)
    allow(writer).to receive(:create!).and_raise(ActiveRecord::RecordInvalid.new(TicketEvent.new))

    expect { ticket.claim!(mentor) }.to raise_error(ActiveRecord::RecordInvalid)
    expect(ticket.reload).to have_attributes(status: "open", mentor: nil)
    expect(TicketEvent.where(ticket_id: ticket.id)).to be_empty
  end
end
