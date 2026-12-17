class Delivery < ApplicationRecord
  belongs_to :user
  belongs_to :order, optional: true

  validates :kind, presence: true
  validates :status, presence: true
end
