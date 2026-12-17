require "rails_helper"

RSpec.describe Categorization do
  subject(:categorization) { described_class.new(item: create(:item), category: create(:category)) }

  it { is_expected.to belong_to(:item) }
  it { is_expected.to belong_to(:category) }
  it { is_expected.to validate_uniqueness_of(:category_id).scoped_to(:item_id) }

  it "backs the one-link-per-pair rule with a unique index" do
    item = create(:item)
    duplicate = described_class.new(item:, category: item.categories.first)

    expect { duplicate.save!(validate: false) }.to raise_error(ActiveRecord::RecordNotUnique)
  end

  it "finds only links to active categories" do
    open_link = create(:item, category: create(:category)).categorizations.first
    create(:item, category: create(:category, active: false))

    expect(described_class.with_active_category).to contain_exactly(open_link)
  end
end
