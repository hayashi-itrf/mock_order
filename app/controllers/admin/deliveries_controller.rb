class Admin::DeliveriesController < ApplicationController
  before_action :require_admin

  def index
    @deliveries = Delivery.includes(:user, :order).order(created_at: :desc)
  end

  def create
    filter = { friend: params[:friend], min_orders: params[:min_orders], product_id: params[:product_id] }

    if params[:message].blank?
      redirect_to admin_users_path(filter), alert: "メッセージを入力してください"
      return
    end

    sent = 0
    failed = 0
    skipped = 0

    User.segment(params).each do |user|
      identity = user.line_identity

      if identity.blank? || identity.friend_status != "following"
        skipped += 1
        next
      end

      if LineNotifier.push(user: user, text: params[:message])
        user.deliveries.create!(kind: "segment", status: "sent", sent_at: Time.current)
        sent += 1
      else
        user.deliveries.create!(kind: "segment", status: "failed")
        failed += 1
      end
    end

    redirect_to admin_users_path(filter),
                notice: "配信しました（送信 #{sent} 件／失敗 #{failed} 件／対象外 #{skipped} 件）"
  end

  private

  def require_admin
    return if current_user&.admin?

    redirect_to root_path, alert: "管理者権限が必要です"
  end
end
