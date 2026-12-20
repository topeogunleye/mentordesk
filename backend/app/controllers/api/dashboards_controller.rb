module Api
  class DashboardsController < ApplicationController
    before_action :disable_caching
    before_action :require_authentication

    def learner
      require_role("learner")
      return if performed?

      render_dashboard(current_user.submitted_tickets)
    end

    def mentor
      require_role("mentor")
      return if performed?

      tickets = Ticket.where(status: "open").or(Ticket.where(mentor: current_user))
      render_dashboard(tickets)
    end

    private

    def render_dashboard(tickets)
      render json: { tickets: tickets.order(created_at: :desc, id: :desc).as_json(only: %i[id title category priority status]) }
    end
  end
end
