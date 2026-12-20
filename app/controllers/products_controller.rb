class ProductsController < ApplicationController
  # 商品一覧と詳細は、ログインしていない人にも見せる（require_login を付けていない）
  def index
    # 並び順を id 順に固定する（DBの返却順は保証されないため、毎回同じ並びにする）
    @products = Product.order(:id)
  end

  def show
    # find は「見つからなければ例外（404）」になる取り方。URLの :id から1件取る
    @product = Product.find(params[:id])
  end
end
