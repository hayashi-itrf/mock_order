class Delivery < ApplicationRecord
  # 配信記録は「誰宛てか」に属する
  belongs_to :user

  # 注文確認の配信には注文が紐づくが、セグメント配信には注文が無い。
  # belongs_to は標準で「相手が必須」なので、ここだけ optional: true で必須を外している（アプリ独自の判断）
  belongs_to :order, optional: true

  # kind は配信の種類（order_confirmation = 注文確認 / segment = セグメント配信）
  validates :kind, presence: true

  # status は結果（sent = 送信成功 / failed = 失敗）
  # ※ kind も status も「決まった値しか作らない」前提で、値そのものの制限は入れていない
  validates :status, presence: true
end