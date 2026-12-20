require "rails_helper"

RSpec.describe User, type: :model do
  it "normalizes email and hashes passwords" do
    user = described_class.create!(
      name: "Test Learner", email: " NORMALIZATION@EXAMPLE.TEST ", role: "learner",
      password: "test-password"
    )
    expect(user.email).to eq("normalization@example.test")
    expect(user.password_digest).not_to eq("test-password")
    expect(user.authenticate("test-password")).to eq(user)
  end

  it "rejects an invalid role and a duplicate account" do
    original = described_class.create!(
      name: "Original", email: "unique@example.test", role: "mentor", password: "test-password"
    )
    duplicate = described_class.new(
      name: "Duplicate", email: original.email.upcase, role: "admin", password: "test-password"
    )
    expect(duplicate).not_to be_valid
    expect(duplicate.errors).to have_key(:email)
    expect(duplicate.errors).to have_key(:role)
  end

  it "enforces allowed roles at the database level" do
    user = described_class.create!(
      name: "Learner", email: "role@example.test", role: "learner", password: "test-password"
    )
    expect {
      described_class.transaction(requires_new: true) { user.update_columns(role: "admin") }
    }.to raise_error(ActiveRecord::StatementInvalid)
  end
end
