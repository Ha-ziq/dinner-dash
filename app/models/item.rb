class Item < ApplicationRecord
  PRICE_LIMIT_CENTS = 1_000_000
  ALLOWED_IMAGE_TYPES = %w[image/png image/jpeg image/webp].freeze
  MAX_IMAGE_SIZE = 5.megabytes
  MENU_SORT_ORDERS = {
    "name" => { name: :asc },
    "price_asc" => { price_cents: :asc, name: :asc },
    "price_desc" => { price_cents: :desc, name: :asc }
  }.freeze

  belongs_to :category
  has_one_attached :image do |attachable|
    attachable.variant :thumbnail, resize_to_limit: [ 200, 200 ]
    attachable.variant :card, resize_to_limit: [ 600, 600 ]
  end

  enum :status, { available: 0, unavailable: 1, retired: 2 }, default: :available, validate: true

  attr_reader :price
  attr_accessor :remove_image

  validates :name, presence: true, length: { in: 2..80, allow_blank: true },
    uniqueness: { scope: :category_id, case_sensitive: false }
  validates :description, length: { maximum: 500 }
  validate :price_input_is_valid
  # When the typed price is already wrong, a second message about the cents it turned into only repeats it.
  validates :price_cents, numericality: { only_integer: true, greater_than: 0, less_than_or_equal_to: PRICE_LIMIT_CENTS },
    unless: -> { errors.include?(:price) }
  validate :image_is_valid

  before_validation :set_price_cents_from_input

  scope :visible, -> { where.not(status: statuses[:retired]) }
  scope :purchasable, -> { available.joins(:category).merge(Category.active) }
  scope :search, lambda { |term|
    if term.present?
      escaped_term = sanitize_sql_like(term.to_s)
      where("items.name ILIKE :term OR items.description ILIKE :term", term: "%#{escaped_term}%")
    else
      all
    end
  }
  scope :in_category, ->(category_id) { category_id.present? ? where(category_id:) : all }
  scope :on_menu, -> { visible.joins(:category).merge(Category.active) }
  # Unknown sort keys fall back to name so bad URL input never reaches SQL.
  # Preloads only what a page needs to build image links. Rails' with_attached_image also loads the
  # stored variant records, but only the separate image request reads those, so Bullet flags them as unused.
  scope :with_image, -> { includes(image_attachment: :blob) }
  scope :sorted_for_menu, ->(key) { order(MENU_SORT_ORDERS.fetch(key.to_s, MENU_SORT_ORDERS["name"])) }

  def price=(value)
    @price = value
    @price_was_assigned = true
  end

  def price
    return BigDecimal(price_cents.to_s) / 100 unless price_cents.nil?
    return @price if @price_was_assigned

    nil
  end

  def to_param
    "#{id}-#{name.parameterize}"
  end

  # Matches the on_menu scope: the item has its own page.
  def on_menu?
    category.active? && !retired?
  end

  # Matches the purchasable scope: the item can go in a cart.
  # The category is checked first so it is always read once it has been preloaded.
  def purchasable?
    category.active? && available?
  end

  private

  def set_price_cents_from_input
    return unless @price_was_assigned

    parsed_price = BigDecimal(@price.to_s)
    self.price_cents = parsed_price.finite? ? (parsed_price * 100).round(0, BigDecimal::ROUND_HALF_UP).to_i : nil
  rescue ArgumentError
    self.price_cents = nil
  end

  def price_input_is_valid
    return unless @price_was_assigned

    parsed_price = BigDecimal(@price.to_s)
    errors.add(:price, "must be a number") unless parsed_price.finite?
    errors.add(:price, "must be less than or equal to 10000.00") if parsed_price.finite? && parsed_price > 10_000
  rescue ArgumentError
    errors.add(:price, "must be a number")
  end

  def image_is_valid
    return unless image.attached?

    errors.add(:image, "must be a PNG, JPEG, or WebP image") unless ALLOWED_IMAGE_TYPES.include?(image.blob.content_type)
    errors.add(:image, "must be 5 MB or smaller") if image.blob.byte_size > MAX_IMAGE_SIZE
  end
end
