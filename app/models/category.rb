class Category < ApplicationRecord
  has_many :items, dependent: :restrict_with_error

  before_validation :generate_slug

  validates :name, presence: true, length: { in: 2..40, allow_blank: true }, uniqueness: { case_sensitive: false }
  validates :slug, presence: true, uniqueness: true
  validates :position, numericality: { only_integer: true, greater_than_or_equal_to: 0 }

  scope :active, -> { where(active: true) }
  scope :ordered, -> { order(:position, :name) }
  scope :with_visible_items, -> { where(id: Item.visible.select(:category_id)) }

  private

  def generate_slug
    self.slug = name.to_s.parameterize if name_changed? || slug.blank?
  end
end
