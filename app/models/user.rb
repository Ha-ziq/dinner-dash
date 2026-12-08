class User < ApplicationRecord
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable

  enum :role, { customer: 0, admin: 1 }, default: :customer, validate: true

  validates :name, presence: true, length: { in: 2..60 }
end
