class User < ApplicationRecord
  ROLES = %w[learner mentor].freeze

  has_secure_password
  normalizes :email, with: ->(email) { email.strip.downcase }

  has_many :authentication_sessions, dependent: :destroy
  has_many :submitted_tickets, class_name: "Ticket", foreign_key: :learner_id, inverse_of: :learner
  has_many :assigned_tickets, class_name: "Ticket", foreign_key: :mentor_id, inverse_of: :mentor
  has_many :ticket_events, foreign_key: :actor_id, inverse_of: :actor

  validates :name, presence: true
  validates :email, presence: true, uniqueness: true, format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :role, inclusion: { in: ROLES }
  validates :password, length: { minimum: 8 }, if: -> { password.present? }
end
