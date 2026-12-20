class CartItemsController < ApplicationController
  # カートの操作は全部ログイン必須
  before_action :require_login

  def index
    # 自分のカートの中身だけ。includes(:product) で商品情報を先読みし、
    # 1行ごとに商品をDBへ聞きに行く（N+1）事態を避ける
    @cart_items = current_user.cart_items.includes(:product)

    # 合計金額はカラムに持たず、その場で計算する
    @total = @cart_items.sum { |item| item.product.price * item.quantity }
  end

  # カートに1個入れる（既に入っている商品なら個数を+1する）
  def create
    product = Product.find(params[:product_id])

    # find_or_initialize_by：既にカートにあればその行、無ければ新しい行（未保存）を返す
    cart_item = current_user.cart_items.find_or_initialize_by(product: product)

    # 新しい行では quantity が nil なので、to_i で 0 として扱ってから +1 する
    new_quantity = cart_item.quantity.to_i + 1

    # 在庫仕様②：カートに入れられるのは在庫数が上限。
    # 超えるなら入れずに、商品ページへ戻して理由を表示する
    if new_quantity > product.stock
      redirect_to product_path(product), alert: "#{product.name}は在庫が#{product.stock}個までです"
      return
    end

    cart_item.quantity = new_quantity
    cart_item.save!
    redirect_to cart_items_path, notice: "カートに入れました"
  end

  def destroy
    # current_user.cart_items の中から探すので、他人のカートの行は指定しても見つからない（消せない）
    item = current_user.cart_items.find(params[:id])
    item.destroy!
    redirect_to cart_items_path, notice: "カートから削除しました"
  end
end
