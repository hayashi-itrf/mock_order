class Order < ApplicationRecord
  # 注文は「注文した人」に属する
  belongs_to :user

  # 注文を消したら、明細も一緒に消える（明細だけ残っても意味がないため）
  has_many :order_items, dependent: :destroy

  # 注文に紐づく配信記録（注文確認の通知）も、注文と一緒に消える
  has_many :deliveries, dependent: :destroy

  # 注文番号は必須で、重複禁止。
  # 番号そのもの（MO-＋タイムスタンプ）は OrdersController 側で作って渡してくるので、
  # ここでは「空でないこと」と「被っていないこと」の番だけをしている
  validates :order_number, presence: true, uniqueness: true

  # 合計金額は必須で、0以上の整数（マイナスの注文は無い）
  validates :total_amount, presence: true, numericality: { only_integer: true, greater_than_or_equal_to: 0 }

  validates :status, presence: true
end