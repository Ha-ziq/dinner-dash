require "rails_helper"

RSpec.describe CategoryPolicy do
  subject(:policy) { described_class.new(user, category) }

  let(:category) { build(:category) }
  let(:user) { build(:user) }

  it "denies category management to customers" do
    expect(policy.index?).to be(false)
    expect(policy.new?).to be(false)
    expect(policy.create?).to be(false)
    expect(policy.edit?).to be(false)
    expect(policy.update?).to be(false)
    expect(policy.destroy?).to be(false)
  end

  context "when there is no user (guest)" do
    let(:user) { nil }

    it "denies every category action" do
      %i[index? new? create? edit? update? destroy?].each do |action|
        expect(policy.public_send(action)).to be(false), "expected #{action} to be false"
      end
    end
  end

  context "when the user is an admin" do
    let(:user) { build(:user, :admin) }

    it "allows category management" do
      expect(policy.index?).to be(true)
      expect(policy.new?).to be(true)
      expect(policy.create?).to be(true)
      expect(policy.edit?).to be(true)
      expect(policy.update?).to be(true)
      expect(policy.destroy?).to be(true)
    end
  end
end
