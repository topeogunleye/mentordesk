class Ticket < ApplicationRecord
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
