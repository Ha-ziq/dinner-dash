require "rails_helper"

RSpec.describe ItemPolicy do
  subject(:policy) { described_class.new(user, item) }

  let(:item) { build(:item) }
  let(:user) { build(:user) }

  it "denies item management to customers" do
    expect(policy.index?).to be(false)
    expect(policy.new?).to be(false)
    expect(policy.create?).to be(false)
    expect(policy.edit?).to be(false)
    expect(policy.update?).to be(false)
    expect(policy.retire?).to be(false)
    expect(policy.restore?).to be(false)
  end

  context "when there is no user (guest)" do
    let(:user) { nil }

    it "denies every item action" do
      %i[index? new? create? edit? update? retire? restore?].each do |action|
        expect(policy.public_send(action)).to be(false), "expected #{action} to be false"
      end
    end
  end

  context "when the user is an admin" do
    let(:user) { build(:user, :admin) }

    it "allows item management" do
      expect(policy.index?).to be(true)
      expect(policy.new?).to be(true)
      expect(policy.create?).to be(true)
      expect(policy.edit?).to be(true)
      expect(policy.update?).to be(true)
      expect(policy.retire?).to be(true)
      expect(policy.restore?).to be(true)
    end
  end
end
