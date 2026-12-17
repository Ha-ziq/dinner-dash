# One link between an item and a category. An item can be in many categories and a category holds
# many items; each pair is stored once (unique index on category_id and item_id).
class Categorization < ApplicationRecord
  belongs_to :item, inverse_of: :categorizations
  belongs_to :category, inverse_of: :categorizations

  validates :category_id, uniqueness: { scope: :item_id }

  scope :with_active_category, -> { joins(:category).merge(Category.active) }
end
