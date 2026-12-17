class Admin::UsersController < ApplicationController
  before_action :require_admin

  def index
    @users = User.segment(params)
    @products = Product.order(:id)
  end

  private

  def require_admin
    return if current_user&.admin?

    redirect_to root_path, alert: "管理者権限が必要です"
  end
end
