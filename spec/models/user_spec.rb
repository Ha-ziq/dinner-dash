require 'rails_helper'

RSpec.describe User, type: :model do
  subject(:user) { build(:user) }

  it { is_expected.to validate_presence_of(:name) }
  it { is_expected.to validate_length_of(:name).is_at_least(2).is_at_most(60) }
  it { is_expected.to have_one(:cart).dependent(:destroy) }
  it { is_expected.to have_many(:orders).dependent(:restrict_with_error) }

  it "cannot be destroyed while it has orders, so order history is kept" do
    order = create(:order, :with_items)

    expect(order.user.destroy).to be(false)
    expect(Order.exists?(order.id)).to be(true)
  end

  it "reports a blank name once, not also as too short" do
    user.name = ""

    user.valid?
    expect(user.errors[:name]).to eq([ "can't be blank" ])
  end

  it "defaults to the customer role" do
    expect(user.role).to eq("customer")
  end

  it "limits roles to customer and admin" do
    expect(user).not_to allow_value("owner").for(:role)
  end

  it "rejects duplicate email addresses regardless of case" do
    create(:user, email: "taylor@example.test")

    expect(build(:user, email: "TAYLOR@example.test")).not_to be_valid
  end

  describe "email confirmation" do
    it "lets an unconfirmed user log in (only ordering waits)" do
      expect(create(:user, :unconfirmed)).to be_active_for_authentication
    end

    it "queues one confirmation email for a new unconfirmed user and none for a confirmed one" do
      expect { create(:user, :unconfirmed) }.to have_enqueued_mail(Devise::Mailer, :confirmation_instructions).once
      expect { create(:user) }.not_to have_enqueued_mail
    end

    it "keeps the old email until a new one is confirmed" do
      user = create(:user, email: "old@example.test")

      user.update!(email: "new@example.test")

      expect(user.reload).to have_attributes(email: "old@example.test", unconfirmed_email: "new@example.test")
      user.confirm
      expect(user.reload).to have_attributes(email: "new@example.test", unconfirmed_email: nil)
    end

    it "does not take an email that another account got in the meantime" do
      user = create(:user, email: "old@example.test")
      user.update!(email: "wanted@example.test")
      create(:user, email: "wanted@example.test")

      expect(user.reload.confirm).to be(false)
      expect(user.reload.email).to eq("old@example.test")
    end

    it "makes only the newest link work when the email is changed twice" do
      user = create(:user)
      user.update!(email: "first@example.test")
      first_token = user.reload.confirmation_token
      user.update!(email: "second@example.test")

      expect(user.reload).to have_attributes(unconfirmed_email: "second@example.test")
      expect(user.confirmation_token).not_to eq(first_token)
      expect(User.confirm_by_token(first_token).errors).to be_present
    end

    it "gives every resend a fresh link with a full 3 days" do
      user = create(:user, :unconfirmed)
      user.update_columns(confirmation_sent_at: 2.days.ago)
      old_token = user.confirmation_token

      user.resend_confirmation_instructions

      expect(user.reload.confirmation_token).not_to eq(old_token)
      expect(user.confirmation_sent_at).to be > 1.minute.ago
    end

    it "changes nothing when a confirmed user asks for a resend" do
      user = create(:user)

      expect { user.resend_confirmation_instructions }.not_to have_enqueued_mail
      expect(user.reload.confirmation_token).to be_nil
    end
  end

  describe "account lock" do
    let(:user) { create(:user) }

    def fail_logins(times)
      times.times { user.valid_for_authentication? { false } }
    end

    it "locks after 5 failed logins in a row, not before" do
      fail_logins(4)
      expect(user.reload).not_to be_access_locked

      fail_logins(1)
      expect(user.reload).to be_access_locked
      expect(user.failed_attempts).to eq(5)
    end

    it "unlocks by itself after 1 hour" do
      fail_logins(5)

      travel 59.minutes
      expect(user.reload).to be_access_locked
      travel 2.minutes
      expect(user.reload).not_to be_access_locked
    end

    it "refuses even the correct password while locked" do
      fail_logins(5)

      expect(user.reload.valid_for_authentication? { true }).to be(false)
    end
  end

  describe "session timeout" do
    it "times out a session idle for more than 30 minutes" do
      user = build(:user)

      expect(user.timedout?(29.minutes.ago)).to be(false)
      expect(user.timedout?(31.minutes.ago)).to be(true)
    end
  end

  it "requires passwords between 8 and 128 characters" do
    expect(build(:user, password: "short", password_confirmation: "short")).not_to be_valid
    expect(build(:user, password: "p" * 129, password_confirmation: "p" * 129)).not_to be_valid
  end
end
