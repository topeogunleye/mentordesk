require "rails_helper"
require "timeout"

RSpec.describe "Concurrent ticket claims", type: :model do
  # Committed setup is required so the worker connections can see the same row.
  self.use_transactional_tests = false

  it "blocks a competing PostgreSQL connection and records exactly one successful claim" do
    users = []
    workers = []
    suffix = SecureRandom.hex(6)
    learner = User.create!(name: "Race learner", email: "race-learner-#{suffix}@example.test", role: "learner", password: "test-password")
    users << learner
    first_mentor = User.create!(name: "First mentor", email: "race-first-#{suffix}@example.test", role: "mentor", password: "test-password")
    users << first_mentor
    second_mentor = User.create!(name: "Second mentor", email: "race-second-#{suffix}@example.test", role: "mentor", password: "test-password")
    users << second_mentor
    ticket = learner.submitted_tickets.create!(title: "Concurrent claim", description: "Two mentors claim at once",
      expected_behavior: "Exactly one assignment", actual_behavior: "Both try", reproduction_steps: "Submit both claims", category: "Rails")
    ready = Queue.new
    start = Queue.new
    winner_locked = Queue.new
    release = Queue.new
    pool = Ticket.connection_pool

    workers << Thread.new do
      pool.with_connection do |connection|
        contender = Ticket.find(ticket.id)
        ready << [ :first, connection.select_value("SELECT pg_backend_pid()") ]
        raise "First contender was not started" unless start.pop(timeout: 10)

        Ticket.transaction do
          contender.claim!(User.find(first_mentor.id))
          winner_locked << true
          raise "Claim lock was not released" unless release.pop(timeout: 15)
        end
        :claimed
      end
    end

    workers << Thread.new do
      pool.with_connection do |connection|
        contender = Ticket.find(ticket.id)
        ready << [ :second, connection.select_value("SELECT pg_backend_pid()") ]
        raise "First claim did not acquire its row lock" unless winner_locked.pop(timeout: 10)

        begin
          contender.claim!(User.find(second_mentor.id))
          :claimed
        rescue Ticket::TransitionConflict
          :conflict
        end
      end
    end

    first = ready.pop(timeout: 10)
    second = ready.pop(timeout: 10)
    expect(first).not_to be_nil
    expect(second).not_to be_nil
    pids = [ first, second ].to_h
    expect(pids.fetch(:first)).not_to eq(pids.fetch(:second))
    start << true

    # Verify actual lock contention, rather than relying on thread scheduling.
    Timeout.timeout(10) do
      pool.with_connection do |connection|
        until connection.select_value("SELECT #{Integer(pids.fetch(:first))} = ANY(pg_blocking_pids(#{Integer(pids.fetch(:second))}))")
          sleep 0.02
        end
      end
    end
    release << true

    expect(workers.map(&:value)).to eq([ :claimed, :conflict ])
    expect(ticket.reload).to have_attributes(status: "in_progress", mentor: first_mentor)
    expect(ticket.ticket_events.sole).to have_attributes(actor: first_mentor, event_type: "claimed")
  ensure
    start&.push(true)
    winner_locked&.push(true)
    release&.push(true)
    workers&.each do |worker|
      worker.kill unless worker.join(15)
    rescue StandardError
      # Thread failures are surfaced by the assertions above. Always clean up committed fixtures.
    end
    if ticket&.persisted?
      TicketEvent.where(ticket_id: ticket.id).delete_all
      Ticket.where(id: ticket.id).delete_all
    end
    User.where(id: users.map(&:id)).delete_all if users&.any?
  end
end
