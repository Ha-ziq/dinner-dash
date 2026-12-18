require "vips" # the image header check uses libvips directly (the Gemfile does not load it at boot)

class Item < ApplicationRecord
  # Also the database check items_price_cents_within_limit; changing it needs a migration too.
  PRICE_LIMIT_CENTS = 1_000_000
  ALLOWED_IMAGE_TYPES = %w[image/png image/jpeg image/webp].freeze
  MAX_IMAGE_SIZE = 5.megabytes
  # Fits 12 and 24 MP phone photos; stops "pixel bombs", small files that claim a huge size.
  MAX_IMAGE_SIDE = 6000
  MENU_SORT_ORDERS = {
    "name" => { name: :asc },
    "price_asc" => { price_cents: :asc, name: :asc },
    "price_desc" => { price_cents: :desc, name: :asc }
  }.freeze

  # Items are never destroyed (they are retired), so dependent only matters for console clean up.
  has_many :categorizations, dependent: :destroy, inverse_of: :item
  has_many :categories, -> { ordered }, through: :categorizations
  has_one_attached :image do |attachable|
    attachable.variant :thumbnail, resize_to_limit: [ 200, 200 ]
    attachable.variant :card, resize_to_limit: [ 600, 600 ]
  end

  enum :status, { available: 0, unavailable: 1, retired: 2 }, default: :available, validate: true

  attr_reader :price
  attr_accessor :remove_image

  # The database has the same limits (CHECK constraints); changing one here also needs a migration.
  validates :name, presence: true, length: { in: 2..80, allow_blank: true }
  # Same rule as the partial index index_items_on_lower_name_not_retired: retired items keep their name
  # but do not reserve it, so only items that are not retired are compared.
  validates :name, uniqueness: { case_sensitive: false, conditions: -> { where.not(status: :retired) } },
    unless: :retired?
  validates :description, length: { maximum: 500 }
  validates :categories, presence: { message: "must have at least one selected" }
  validate :price_input_is_valid
  # When the typed price is already wrong, a second message about the cents it turned into only repeats it.
  validates :price_cents, numericality: { only_integer: true, greater_than: 0, less_than_or_equal_to: PRICE_LIMIT_CENTS },
    unless: -> { errors.include?(:price) }
  validate :image_is_valid

  before_validation :set_price_cents_from_input

  scope :visible, -> { where.not(status: statuses[:retired]) }
  # A subquery instead of a join: with a join, an item in two active categories would come back twice.
  scope :in_active_category, -> { where(id: Categorization.with_active_category.select(:item_id)) }
  scope :purchasable, -> { available.in_active_category }
  scope :search, lambda { |term|
    if term.present?
      escaped_term = sanitize_sql_like(term.to_s)
      where("items.name ILIKE :term OR items.description ILIKE :term", term: "%#{escaped_term}%")
    else
      all
    end
  }
  # Takes one category id or a list of them.
  scope :in_category, lambda { |category_id|
    category_id.present? ? where(id: Categorization.where(category_id:).select(:item_id)) : all
  }
  scope :on_menu, -> { visible.in_active_category }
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

  # The active categories, by position, that show this item on the menu.
  def menu_categories
    categories.select(&:active?)
  end

  # Matches the on_menu scope: the item has its own page.
  # The categories are checked first so they are always read once they have been preloaded.
  def on_menu?
    menu_categories.any? && !retired?
  end

  # Matches the purchasable scope: the item can go in a cart.
  def purchasable?
    menu_categories.any? && available?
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
    image_dimensions_are_valid unless errors.include?(:image)
  end

  # Only a file attached now is checked: stored images passed this when they were uploaded. libvips
  # reads just the header for width and height and decodes no pixels, so a pixel bomb costs nothing
  # here. blob.metadata cannot be used: Active Storage fills it in a background job after the save.
  def image_dimensions_are_valid
    bytes = new_image_bytes or return
    header = Vips::Image.new_from_buffer(bytes, "")
    return if header.width <= MAX_IMAGE_SIDE && header.height <= MAX_IMAGE_SIDE

    errors.add(:image, "must be at most #{MAX_IMAGE_SIDE} pixels wide and #{MAX_IMAGE_SIDE} pixels tall")
  rescue Vips::Error
    errors.add(:image, "could not be read as an image")
  end

  # Anything with a file path (a form upload, a seed's File) is read by path in binary mode: on
  # Windows its stream may be in text mode, which stops at the first \x1A byte. An in-memory io is
  # read and rewound for Active Storage. A stored blob or signed id gives nil.
  def new_image_bytes
    attachable = attachment_changes["image"]&.attachable
    attachable = attachable[:io] if attachable.is_a?(Hash)
    return File.binread(attachable.path) if attachable.respond_to?(:path)

    attachable.rewind.then { attachable.read.tap { attachable.rewind } } if attachable.respond_to?(:read)
  end
end
