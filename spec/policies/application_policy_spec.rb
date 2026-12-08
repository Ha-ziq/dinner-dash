require "rails_helper"

RSpec.describe ApplicationPolicy do
  subject(:policy) { described_class.new(user, :record) }

  let(:user) { create(:user) }

  it "denies every standard action by default" do
    expect(policy).not_to be_index
    expect(policy).not_to be_show
    expect(policy).not_to be_create
    expect(policy).not_to be_new
    expect(policy).not_to be_update
    expect(policy).not_to be_edit
    expect(policy).not_to be_destroy
  end
end
