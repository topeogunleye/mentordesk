require "rails_helper"

RSpec.describe "Demo seed data" do
  it "creates synthetic tickets and events without duplicates" do
    2.times { load Rails.root.join("db/seeds.rb") }

    learner = User.find_by!(email: "learner@example.test")
    mentor = User.find_by!(email: "mentor@example.test")
    expect(learner.role).to eq("learner")
    expect(mentor.role).to eq("mentor")
    expect(learner.submitted_tickets.count).to eq(3)
    expect(learner.submitted_tickets.flat_map(&:ticket_events).size).to eq(3)
  end
end
