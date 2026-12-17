class User < ApplicationRecord
  has_secure_password
  has_one :line_identity, dependent: :destroy
  has_many :orders, dependent: :destroy
  has_many :cart_items, dependent: :destroy
  has_many :deliveries, dependent: :destroy
  validates :name, presence: true
  validates :email, presence: true, uniqueness: true

  def self.segment(params)
    users = includes(:line_identity, orders: :order_items).order(:id)

    if params[:friend] == "following"
      users = users.select { |user| user.line_identity&.friend_status == "following" }
    end

    if params[:min_orders].present?
      min = params[:min_orders].to_i
      users = users.select { |user| user.orders.size >= min }
    end

    if params[:product_id].present?
      product_id = params[:product_id].to_i
      users = users.select do |user|
        user.orders.any? do |order|
          order.order_items.any? { |item| item.product_id == product_id }
        end
      end
    end

    users
  end
end
