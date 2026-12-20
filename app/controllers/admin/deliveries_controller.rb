# 管理画面：配信履歴の表示と、セグメント配信の実行
class Admin::DeliveriesController < ApplicationController
  # 門番：管理者以外は入れない
  before_action :require_admin

  def index
    # 配信履歴を新しい順に。宛先ユーザーと注文を includes で先読みする（N+1回避）
    @deliveries = Delivery.includes(:user, :order).order(created_at: :desc)
  end

  # セグメント配信の実行
  def create
    # 配信後に顧客一覧へ戻るとき、今の絞り込み条件を引き継ぐための控え
    filter = { friend: params[:friend], min_orders: params[:min_orders], product_id: params[:product_id] }

    # メッセージが空なら送らない
    if params[:message].blank?
      redirect_to admin_users_path(filter), alert: "メッセージを入力してください"
      return
    end

    sent = 0
    failed = 0
    skipped = 0

    # 対象は、一覧の絞り込みとまったく同じ条件で選び直す（User.segment を再実行）。
    # 「一覧で見えていた人」と「配信される人」がズレないのがこの作りの肝
    User.segment(params).each do |user|
      identity = user.line_identity

      # 送れるのは「LINE連携済み かつ 友だち状態が following」の人だけ。
      # それ以外は対象外として数える（絞り込み条件に合っていても送らない）
      if identity.blank? || identity.friend_status != "following"
        skipped += 1
        next
      end

      # 送信し、結果を Delivery に記録する（記録は呼び出し側の仕事。LineNotifier は送るだけ）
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

  # 管理者チェック。Admin::UsersController にも同じ内容を書いている（共通化はしていない）
  def require_admin
    return if current_user&.admin?

    redirect_to root_path, alert: "管理者権限が必要です"
  end
end