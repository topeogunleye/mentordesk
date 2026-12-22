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

    rescue_from Ticket::InvalidTransition do |error|
      render json: { error: error.message }, status: :unprocessable_content
    end

    def show
      payload = Ticket.transaction do
        ticket = Ticket.visible_to(current_user).lock("FOR SHARE").find(params[:id])
        ticket_payload(ticket)
      end
      render json: { ticket: payload }
    end

    def create
      require_role("learner", message: "Only learners can create tickets.")
      return if performed?

      payload = Ticket.transaction do
        record = current_user.submitted_tickets.create!(ticket_params)
        record.ticket_events.create!(actor: current_user, event_type: "created", details: { status: record.status })
        ticket_payload(record)
      end
      render json: { ticket: payload }, status: :created
    end

    def claim
      require_role("mentor", message: "Only mentors can claim tickets.")
      return if performed?

      transition_ticket { |ticket| ticket.claim!(current_user) }
    end

    def resolve
      require_role("mentor", message: "Only mentors can resolve tickets.")
      return if performed?

      explanation = params[:resolution]
      transition_ticket { |ticket| ticket.resolve!(current_user, explanation.is_a?(String) ? explanation.strip : nil) }
    end

    def reopen
      transition_ticket { |ticket| ticket.reopen!(current_user, params[:reason]) }
    end

    private

    def ticket_params
      params.expect(ticket: %i[title description reproduction_steps expected_behavior actual_behavior category priority])
    end

    def transition_ticket
      payload = Ticket.transaction do
        ticket = Ticket.find(params[:id])
        yield ticket
        ticket_payload(ticket)
      end
      render json: { ticket: payload }
    end

    def ticket_payload(ticket)
      events = ticket.ticket_events.includes(:actor).order(:created_at, :id).map do |event|
        event.as_json(only: %i[id event_type created_at details]).merge(actor: event.actor.as_json(only: %i[id name role]))
      end

      ticket.as_json(
        only: %i[id title description reproduction_steps expected_behavior actual_behavior category priority status resolution created_at updated_at]
      ).merge(learner: ticket.learner.as_json(only: %i[id name]), mentor: ticket.mentor&.as_json(only: %i[id name]), events: events)
    end
  end
end
