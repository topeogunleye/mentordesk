if Rails.env.development? || Rails.env.test?
  demo_password = ENV.fetch("DEMO_PASSWORD", "mentordesk-demo")

  learner = User.find_or_create_by!(email: "learner@example.test") do |user|
    user.name = "Alex Learner"
    user.role = "learner"
    user.password = demo_password
  end

  User.find_or_create_by!(email: "mentor@example.test") do |user|
    user.name = "Sam Mentor"
    user.role = "mentor"
    user.password = demo_password
  end

  demo_tickets = [
    {
      title: "React counter only increments once",
      description: "A practice app calls setCount(count + 1) twice inside one click handler.",
      reproduction_steps: "Start at zero and click Increment twice once.",
      expected_behavior: "The displayed count increases by two.",
      actual_behavior: "The displayed count increases by one.",
      category: "React",
      priority: "normal"
    },
    {
      title: "API response has an unexpected shape",
      description: "A JavaScript request assumes the response is an array.",
      reproduction_steps: "Load the fictional API response containing an items property.",
      expected_behavior: "The list displays each returned item.",
      actual_behavior: "The application throws a TypeError.",
      category: "JavaScript",
      priority: "high"
    },
    {
      title: "Git merge conflict blocks collaboration",
      description: "Two fictional teammates edited the same function in separate branches.",
      reproduction_steps: "Merge the feature branch into the local main branch.",
      expected_behavior: "The changes are integrated.",
      actual_behavior: "Git reports a merge conflict.",
      category: "Git",
      priority: "normal"
    }
  ]

  demo_tickets.each do |attributes|
    Ticket.transaction do
      ticket = Ticket.find_or_create_by!(learner: learner, title: attributes[:title]) do |record|
        record.assign_attributes(attributes)
      end

      TicketEvent.find_or_create_by!(ticket: ticket, event_type: "created") do |event|
        event.actor = learner
        event.details = { "status" => "open" }
      end
    end
  end
end
