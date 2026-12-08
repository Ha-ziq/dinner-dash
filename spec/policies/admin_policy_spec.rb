require "rails_helper"

RSpec.describe AdminPolicy do
  subject(:policy) { described_class.new(user, :admin) }

  context "when the visitor is a guest" do
    let(:user) { nil }

    it { is_expected.not_to be_access }
  end

  context "when the visitor is a customer" do
    let(:user) { build(:user) }

    it { is_expected.not_to be_access }
  end

  context "when the visitor is an admin" do
    let(:user) { build(:user, :admin) }

    it { is_expected.to be_access }
  end
end
