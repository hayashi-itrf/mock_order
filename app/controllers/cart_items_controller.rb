class CartItemsController < ApplicationController
  before_action :require_login

  def index
    @cart_items = current_user.cart_items.includes(:product)
    @total = @cart_items.sum { |item| item.product.price * item.quantity }
  end

  def create
    product = Product.find(params[:product_id])
    cart_item = current_user.cart_items.find_or_initialize_by(product: product)
    new_quantity = cart_item.quantity.to_i + 1

    if new_quantity > product.stock
      redirect_to product_path(product), alert: "#{product.name}は在庫が#{product.stock}個までです"
      return
    end

    cart_item.quantity = new_quantity
    cart_item.save!
    redirect_to cart_items_path, notice: "カートに入れました"
  end

  def destroy
    item = current_user.cart_items.find(params[:id])
    item.destroy!
    redirect_to cart_items_path, notice: "カートから削除しました"
  end
end
