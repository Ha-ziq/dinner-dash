require "rails_helper"

RSpec.describe OrderPolicy do
  let(:owner) { create(:user) }
  let(:other_customer) { create(:user) }
  let(:admin) { create(:user, :admin) }

  def order_with_status(status)
    create(:order, :with_items, user: owner, status:)
  end

  describe "#index?" do
    it "allows signed in customers and admins, not guests" do
      expect(described_class.new(owner, Order).index?).to be(true)
      expect(described_class.new(admin, Order).index?).to be(true)
      expect(described_class.new(nil, Order).index?).to be(false)
    end
  end

  describe "#show?" do
    let(:order) { order_with_status(:ordered) }

    it "allows the owner and admins only" do
      expect(described_class.new(owner, order).show?).to be(true)
      expect(described_class.new(admin, order).show?).to be(true)
      expect(described_class.new(other_customer, order).show?).to be(false)
      expect(described_class.new(nil, order).show?).to be(false)
    end
  end

  describe "#cancel?" do
    # status => [owner may cancel, admin may cancel]
    {
      ordered: [ true, true ],
      preparing: [ false, true ],
      completed: [ false, false ],
      cancelled: [ false, false ]
    }.each do |status, (owner_allowed, admin_allowed)|
      context "when the order is #{status}" do
        let(:order) { order_with_status(status) }

        it "gives the owner #{owner_allowed}, the admin #{admin_allowed}, others false" do
          expect(described_class.new(owner, order).cancel?).to be(owner_allowed)
          expect(described_class.new(admin, order).cancel?).to be(admin_allowed)
          expect(described_class.new(other_customer, order).cancel?).to be(false)
          expect(described_class.new(nil, order).cancel?).to be(false)
        end
      end
    end
  end

  describe "#update_status?" do
    %i[ordered preparing completed cancelled].each do |status|
      it "allows only admins for a #{status} order (the service checks the move itself)" do
        order = order_with_status(status)

        expect(described_class.new(admin, order).update_status?).to be(true)
        expect(described_class.new(owner, order).update_status?).to be(false)
        expect(described_class.new(other_customer, order).update_status?).to be(false)
        expect(described_class.new(nil, order).update_status?).to be(false)
      end
    end
  end

  describe "Scope" do
    let!(:own_order) { order_with_status(:ordered) }
    let!(:other_order) { create(:order, :with_items, user: other_customer) }

    def resolve(user)
      described_class::Scope.new(user, Order).resolve
    end

    it "gives customers only their orders, admins all orders, guests none" do
      expect(resolve(owner)).to eq([ own_order ])
      expect(resolve(admin)).to contain_exactly(own_order, other_order)
      expect(resolve(nil)).to be_empty
    end
  end
end
