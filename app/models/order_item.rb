class OrderItem < ApplicationRecord
  # 注文明細は「どの注文の」「どの商品か」に属する
  belongs_to :order
  belongs_to :product

  # product_name と unit_price は、注文した時点の名前と価格のコピー（スナップショット）。
  # 後で商品名や価格が変わっても、注文履歴の表示が変わらないようにするための判断
  validates :product_name, presence: true
  validates :unit_price, presence: true, numericality: { only_integer: true, greater_than_or_equal_to: 0 }

  # 個数は1以上の整数
  validates :quantity, presence: true, numericality: { only_integer: true, greater_than: 0 }
end