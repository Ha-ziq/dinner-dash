require "rails_helper"
require Rails.root.join("db/migrate/20261211095435_add_confirmable_to_users")

# PostgreSQL runs schema changes inside the test transaction, so they are rolled back afterwards.
RSpec.describe AddConfirmableToUsers do
  let(:migration) { described_class.new.tap { |m| m.verbose = false } }

  after { User.reset_column_information }

  it "marks every account that existed before as confirmed" do
    existing = create(:user, :unconfirmed)
    migration.migrate(:down)
    User.reset_column_information

    migration.migrate(:up)
    User.reset_column_information

    expect(existing.reload.confirmed_at).to be_present
    expect(User.where(confirmed_at: nil)).to be_empty
  end

  it "removes the columns again when rolled back" do
    migration.migrate(:down)
    User.reset_column_information

    expect(User.column_names).not_to include("confirmation_token", "confirmed_at", "confirmation_sent_at",
      "unconfirmed_email")

    migration.migrate(:up)
  end
end
