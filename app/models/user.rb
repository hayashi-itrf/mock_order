class User < ApplicationRecord
  has_secure_password
  has_one :line_identity, dependent: :destroy
  has_many :orders, dependent: :destroy
  has_many :cart_items, dependent: :destroy
  has_many :deliveries, dependent: :destroy
  validates :name, presence: true
  validates :email, presence: true, uniqueness: true
end
