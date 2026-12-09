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

  it "requires passwords between 8 and 128 characters" do
    expect(build(:user, password: "short", password_confirmation: "short")).not_to be_valid
    expect(build(:user, password: "p" * 129, password_confirmation: "p" * 129)).not_to be_valid
  end
end
