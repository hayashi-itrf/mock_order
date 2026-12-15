class OrdersController < ApplicationController
  before_action :require_login

  def index
    @orders = current_user.orders.order(ordered_at: :desc)
  end

  def show
    @order = current_user.orders.find(params[:id])
  end

  def create
    cart_items = current_user.cart_items.includes(:product)
    if cart_items.empty?
      redirect_to cart_items_path, alert: "カートが空です"
      return
    end

    insufficient = cart_items.select { |item| item.quantity > item.product.stock }
    if insufficient.any?
      names = insufficient.map { |item| item.product.name }.join("、")
      redirect_to cart_items_path, alert: "#{names}の在庫が不足しています"
      return
    end

    order = nil
    ActiveRecord::Base.transaction do
      total = cart_items.sum { |item| item.product.price * item.quantity }
      order = current_user.orders.create!(
        order_number: "MO-#{Time.current.strftime('%Y%m%d%H%M%S')}",
        total_amount: total,
        status: "ordered",
        ordered_at: Time.current
      )
      cart_items.each do |item|
        order.order_items.create!(
          product: item.product,
          product_name: item.product.name,
          unit_price: item.product.price,
          quantity: item.quantity
        )
        item.product.update!(stock: item.product.stock - item.quantity)
      end
      current_user.cart_items.destroy_all
    end


    if current_user.line_identity.present?
      lines = order.order_items.map { |item| "#{item.product_name} × #{item.quantity}" }
      text = "ご注文ありがとうございます\n注文番号：#{order.order_number}\n#{lines.join("\n")}\n合計：#{order.total_amount}円"
      delivery = order.deliveries.create!(user: current_user, kind: "order_confirmation", status: "pending")
      if LineNotifier.push(user: current_user, text: text)
        delivery.update!(status: "sent", sent_at: Time.current)
        order.update!(line_notified_at: Time.current)
      else
        delivery.update!(status: "failed")
      end
    end
    redirect_to order_path(order), notice: "注文が完了しました"

  end
end
