class Order < ApplicationRecord
  include OrderStatusTimes

  # The fields a customer fills in at checkout. Totals, status and the order number are set by the app.
  CHECKOUT_FIELDS = %i[fulfillment_type customer_name phone address_line1 address_line2 city postal_code notes].freeze
  ADDRESS_FIELDS = %i[address_line1 address_line2 city postal_code].freeze
  ORDER_NUMBER_CHARACTERS = [ *"A".."Z", *"0".."9" ].freeze
  PHONE_FORMAT = /\A[0-9+\-\s()]{7,20}\z/
  NOTES_MAX_LENGTH = 300
  # The only allowed status changes. Every status change in the app checks this table.
  STATUS_TRANSITIONS = {
    "ordered" => %w[preparing cancelled],
    "preparing" => %w[completed cancelled],
    "completed" => [],
    "cancelled" => []
  }.freeze
  # The column that records when an order reached each status.
  STATUS_TIMESTAMPS = {
    "ordered" => :placed_at, "preparing" => :preparing_at, "completed" => :completed_at, "cancelled" => :cancelled_at
  }.freeze

  belongs_to :user
  # The app never destroys orders. This only cleans up if one is removed by hand in the console.
  has_many :order_items, -> { order(:id) }, dependent: :destroy, inverse_of: :order

  enum :status, { ordered: 0, preparing: 1, completed: 2, cancelled: 3 }, default: :ordered, validate: true
  enum :fulfillment_type, { delivery: 0, pickup: 1 }, validate: true

  # Browsers send line breaks in a textarea as \r\n, which would count twice against the notes limit.
  normalizes :notes, with: ->(notes) { notes.gsub("\r\n", "\n").strip.presence }
  normalizes :customer_name, :phone, *ADDRESS_FIELDS, with: ->(value) { value.strip.presence }

  before_validation :assign_order_number, on: :create
  before_validation :clear_address, if: :pickup?

  validates :order_number, presence: true, uniqueness: true
  # Lengths below (phone through PHONE_FORMAT) are also CHECK constraints; changing one needs a migration too.
  validates :customer_name, presence: true, length: { in: 2..60, allow_blank: true }
  validates :phone, presence: true,
    format: { with: PHONE_FORMAT, allow_blank: true, message: "must be 7 to 20 digits, spaces or + - ( )" }
  validates :address_line1, :city, presence: true, if: :delivery?
  validates :address_line1, :address_line2, :city, length: { maximum: 100 }
  validates :postal_code, length: { maximum: 20 }
  validates :notes, length: { maximum: NOTES_MAX_LENGTH }
  validates :subtotal_cents, :delivery_fee_cents, :total_cents,
    numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validates :placed_at, presence: true
  validate :total_matches_parts
  validate :has_order_items
  validate :each_item_listed_once

  scope :recent, -> { order(placed_at: :desc, id: :desc) }
  scope :placed_between, ->(period) { where(placed_at: period) }
  scope :completed_between, ->(period) { where(completed_at: period) }
  # Unknown statuses fall back to all orders so bad filter input never raises.
  scope :with_status, ->(status) { statuses.key?(status.to_s) ? where(status:) : all }
  # Admin search on order number, customer name and the account email. Wildcards typed by the
  # admin (% and _) are escaped, so they match themselves.
  scope :search, lambda { |term|
    if term.present?
      pattern = "%#{sanitize_sql_like(term.to_s)}%"
      joins(:user).where(
        "orders.order_number ILIKE :pattern OR orders.customer_name ILIKE :pattern OR users.email ILIKE :pattern",
        pattern:
      )
    else
      all
    end
  }

  # Orders per status plus "all", from one GROUP BY query. Statuses with no orders count 0.
  def self.count_by_status
    counts = group(:status).count
    statuses.keys.index_with { |status| counts.fetch(status, 0) }.merge("all" => counts.values.sum)
  end

  # { order_id => total quantity } for a page of orders, in one grouped query instead of one per row.
  def self.item_counts_for(orders)
    OrderItem.where(order_id: orders.map(&:id)).group(:order_id).sum(:quantity)
  end

  def self.delivery_fee_cents_for(fulfillment_type)
    fulfillment_type.to_s == "delivery" ? Rails.configuration.x.dinner_dash.delivery_fee_cents : 0
  end

  # DD-YYMMDD-XXXXX with five random letters and digits. It is never based on the id,
  # so order numbers do not reveal how many orders the restaurant gets.
  def self.generate_order_number(time = Time.current)
    loop do
      candidate = "DD-#{time.strftime('%y%m%d')}-#{SecureRandom.alphanumeric(5, chars: ORDER_NUMBER_CHARACTERS)}"
      break candidate unless exists?(order_number: candidate)
    end
  end

  def next_statuses
    STATUS_TRANSITIONS.fetch(status)
  end

  def can_transition_to?(new_status)
    next_statuses.include?(new_status.to_s)
  end

  # Total quantity of all lines. Uses the loaded lines when the list page preloads them.
  def item_count
    order_items.sum(&:quantity)
  end

  private

  def assign_order_number
    self.order_number ||= self.class.generate_order_number(placed_at || Time.current)
  end

  # A pickup order has no address, even if one was typed before switching to pickup.
  def clear_address
    ADDRESS_FIELDS.each { |field| self[field] = nil }
  end

  def total_matches_parts
    return if [ subtotal_cents, delivery_fee_cents, total_cents ].any?(&:nil?)
    return if total_cents == subtotal_cents + delivery_fee_cents

    errors.add(:total_cents, "must equal the subtotal plus the delivery fee")
  end

  def has_order_items
    errors.add(:base, "An order needs at least one item.") if order_items.empty?
  end

  # The unique index on order_items (order_id, item_id) is the real guarantee. This in-memory check
  # catches a repeat while the order and its lines are still unsaved, so the caller gets a
  # validation error instead of ActiveRecord::RecordNotUnique.
  def each_item_listed_once
    item_ids = order_items.map(&:item_id)
    errors.add(:base, "An order can list each item only once.") if item_ids.uniq.size < item_ids.size
  end
end
