# 管理画面：顧客一覧（セグメント絞り込みつき）
class Admin::UsersController < ApplicationController
  # 門番：管理者以外は入れない
  before_action :require_admin

  def index
    # 絞り込みの本体は User.segment 側。このコントローラは「呼んで渡す」窓口
    @users = User.segment(params)

    # 絞り込みフォームの「購入した商品」の選択肢用に、商品も渡す
    @products = Product.order(:id)
  end

  private

  # 管理者チェック。ApplicationController の require_login とは別の門番で、
  # Admin::DeliveriesController にも同じ内容を書いている（共通化はしていない）
  def require_admin
    return if current_user&.admin?

    redirect_to root_path, alert: "管理者権限が必要です"
  end
end
