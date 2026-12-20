class TicketEvent < ApplicationRecord
  EVENT_TYPES = %w[created claimed resolved reopened].freeze

  belongs_to :ticket, inverse_of: :ticket_events
  belongs_to :actor, class_name: "User", inverse_of: :ticket_events

  validates :event_type, inclusion: { in: EVENT_TYPES }
  validate :details_is_an_object

  private

  def details_is_an_object
    errors.add(:details, "must be an object") unless details.is_a?(Hash)
  end
end
