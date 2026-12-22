class Ticket < ApplicationRecord
  class TransitionConflict < StandardError; end
  class ForbiddenTransition < StandardError; end

  STATUSES = %w[open in_progress resolved].freeze
  PRIORITIES = %w[low normal high urgent].freeze

  belongs_to :learner, class_name: "User", inverse_of: :submitted_tickets
  belongs_to :mentor, class_name: "User", inverse_of: :assigned_tickets, optional: true
  has_many :ticket_events, inverse_of: :ticket

  validates :title, :description, :expected_behavior, :actual_behavior, :reproduction_steps, :category,
    presence: true
  validates :status, inclusion: { in: STATUSES }
  validates :priority, inclusion: { in: PRIORITIES }
  validate :participant_roles
  validate :lifecycle_consistency

  def self.visible_to(user)
    case user.role
    when "learner"
      where(learner: user)
    when "mentor"
      where(status: "open").or(where(mentor: user))
    else
      none
    end
  end

  def claim!(actor)
    raise ForbiddenTransition, "Only mentors can claim tickets." unless actor.role == "mentor"

    with_lock do
      raise TransitionConflict, "This ticket is no longer available to claim." unless status == "open" && mentor_id.nil?

      update!(mentor: actor, status: "in_progress")
      ticket_events.create!(actor: actor, event_type: "claimed", details: { from: "open", status: status })
    end
  end

  def resolve!(actor, explanation)
    raise ForbiddenTransition, "Only mentors can resolve tickets." unless actor.role == "mentor"

    with_lock do
      raise TransitionConflict, "Only an in-progress ticket can be resolved." unless status == "in_progress"
      raise ForbiddenTransition, "Only the assigned mentor can resolve this ticket." unless mentor_id == actor.id

      update!(status: "resolved", resolution: explanation)
      ticket_events.create!(actor: actor, event_type: "resolved",
        details: { from: "in_progress", status: status, resolution: resolution })
    end
  end

  private

  def participant_roles
    errors.add(:learner, "must have the learner role") if learner && learner.role != "learner"
    errors.add(:mentor, "must have the mentor role") if mentor && mentor.role != "mentor"
  end

  def lifecycle_consistency
    case status
    when "open"
      errors.add(:mentor, "must be unassigned while open") if mentor
      errors.add(:resolution, "must be empty while open") unless resolution.nil?
    when "in_progress"
      errors.add(:mentor, "must be assigned while in progress") unless mentor
      errors.add(:resolution, "must be empty while in progress") unless resolution.nil?
    when "resolved"
      errors.add(:mentor, "must be assigned when resolved") unless mentor
      errors.add(:resolution, "must be present when resolved") if resolution.blank?
    end
  end
end
