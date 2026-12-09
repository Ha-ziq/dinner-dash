class User < ApplicationRecord
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable

  # A cart is not order history, so it goes with its user.
  has_one :cart, dependent: :destroy
  # Order history must survive, so a user who has orders cannot be destroyed.
  has_many :orders, dependent: :restrict_with_error

  enum :role, { customer: 0, admin: 1 }, default: :customer, validate: true

  validates :name, presence: true, length: { in: 2..60 }
end
