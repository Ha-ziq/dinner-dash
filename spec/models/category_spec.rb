require "rails_helper"

RSpec.describe Category do
  subject(:category) { build(:category) }

  it { is_expected.to validate_presence_of(:name) }
  it { is_expected.to validate_length_of(:name).is_at_least(2).is_at_most(40) }
  it { is_expected.to validate_numericality_of(:position).only_integer.is_greater_than_or_equal_to(0) }
  it { is_expected.to have_many(:items).dependent(:restrict_with_error) }

  it "reports a blank name once, not also as too short" do
    category.name = ""

    category.valid?
    expect(category.errors[:name]).to eq([ "can't be blank" ])
  end

  it "generates a slug from its name" do
    category.name = "Hot Drinks"

    expect(category).to be_valid
    expect(category.slug).to eq("hot-drinks")
  end

  it "updates the slug when the name changes" do
    category.save!
    category.update!(name: "Cold Drinks")

    expect(category.slug).to eq("cold-drinks")
  end

  it "validates names without regard to case" do
    create(:category, name: "Starters")
    duplicate = build(:category, name: "STARTERS")

    expect(duplicate).not_to be_valid
    expect(duplicate.errors[:name]).to include("has already been taken")
  end

  it "orders by position and then name" do
    later = create(:category, name: "Mains", position: 2)
    first = create(:category, name: "Desserts", position: 1)
    second = create(:category, name: "Starters", position: 1)

    expect(described_class.ordered).to eq([ first, second, later ])
  end

  it "finds categories that have at least one visible item" do
    with_available = create(:category)
    create(:item, category: with_available)
    with_sold_out = create(:category)
    create(:item, :unavailable, category: with_sold_out)
    only_retired = create(:category)
    create(:item, :retired, category: only_retired)
    empty = create(:category)

    expect(described_class.with_visible_items).to contain_exactly(with_available, with_sold_out)
    expect(described_class.with_visible_items).not_to include(only_retired, empty)
  end

  it "prevents destroying a category that contains items" do
    create(:item, category:)

    expect(category.destroy).to be(false)
    expect(category.errors[:base]).to include("Cannot delete record because dependent items exist")
  end
end
