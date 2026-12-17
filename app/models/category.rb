class Category < ApplicationRecord
  # A category that still holds items cannot be deleted (the admin deactivates it instead), so no
  # item is ever left without a category.
  has_many :categorizations, dependent: :restrict_with_error, inverse_of: :category
  has_many :items, through: :categorizations

  before_validation :generate_slug

  # The database has the same limits (CHECK constraints); changing one here also needs a migration.
  validates :name, presence: true, length: { in: 2..40, allow_blank: true }, uniqueness: { case_sensitive: false }
  validates :slug, presence: true, uniqueness: true
  validates :position, numericality: { only_integer: true, greater_than_or_equal_to: 0 }

  scope :active, -> { where(active: true) }
  scope :ordered, -> { order(:position, :name) }
  scope :with_visible_items, -> { where(id: Categorization.joins(:item).merge(Item.visible).select(:category_id)) }

  private

  def generate_slug
    self.slug = name.to_s.parameterize if name_changed? || slug.blank?
  end
end
