class AuthenticationSession < ApplicationRecord
  LIFETIME = 8.hours

  belongs_to :user

  def self.digest(token)
    Digest::SHA256.hexdigest(token)
  end

  def self.issue!(user)
    token = SecureRandom.hex(32)
    create!(user: user, token_digest: digest(token), expires_at: LIFETIME.from_now)
    token
  end

  def self.lookup(token)
    return unless token

    where("expires_at > ?", Time.current).find_by(token_digest: digest(token))
  end
end
