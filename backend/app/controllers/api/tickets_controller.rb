module Api
  class TicketsController < ApplicationController
    before_action :disable_caching
    before_action :require_authentication

    rescue_from ActiveRecord::RecordNotFound do
      render json: { error: "Ticket not found." }, status: :not_found
    end

    rescue_from ActiveRecord::RecordInvalid do |error|
      render json: { error: error.record.errors.full_messages.to_sentence }, status: :unprocessable_content
    end

    rescue_from ActionController::ParameterMissing do |error|
      render json: { error: "Invalid or missing parameter: #{error.param}." }, status: :bad_request
    end

    rescue_from Ticket::TransitionConflict do |error|
      render json: { error: error.message }, status: :conflict
    end

    rescue_from Ticket::ForbiddenTransition do |error|
      render json: { error: error.message }, status: :forbidden
    end

    def show
      render_ticket(Ticket.visible_to(current_user).includes(:learner, :mentor).find(params[:id]))
    end

    def create
      require_role("learner", message: "Only learners can create tickets.")
      return if performed?

      ticket = Ticket.transaction do
        record = current_user.submitted_tickets.create!(ticket_params)
        record.ticket_events.create!(actor: current_user, event_type: "created", details: { status: record.status })
        record
      end
      render_ticket(ticket, status: :created)
    end

    def claim
      require_role("mentor", message: "Only mentors can claim tickets.")
      return if performed?

      ticket = Ticket.find(params[:id])
      ticket.claim!(current_user)
      render_ticket(ticket)
    end

    def resolve
      require_role("mentor", message: "Only mentors can resolve tickets.")
      return if performed?

      ticket = Ticket.find(params[:id])
      explanation = params[:resolution]
      ticket.resolve!(current_user, explanation.is_a?(String) ? explanation.strip : nil)
      render_ticket(ticket)
    end

    private

    def ticket_params
      params.expect(ticket: %i[title description reproduction_steps expected_behavior actual_behavior category priority])
    end

    def render_ticket(ticket, status: :ok)
      render json: {
        ticket: ticket.as_json(
          only: %i[id title description reproduction_steps expected_behavior actual_behavior category priority status resolution created_at updated_at]
        ).merge(learner: ticket.learner.as_json(only: %i[id name]), mentor: ticket.mentor&.as_json(only: %i[id name]))
      }, status: status
    end
  end
end
