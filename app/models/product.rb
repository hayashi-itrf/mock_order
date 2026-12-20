class Product < ApplicationRecord
  # 商品を消したら、その商品が入っているカートの中身も一緒に消える
  has_many :cart_items, dependent: :destroy

  # 注文明細には dependent を付けていない（アプリ独自の判断）。
  # 注文明細は購入履歴の証跡なので、商品を消しても履歴は残す
  has_many :order_items

  validates :name, presence: true

  # 価格と在庫は0以上の整数。在庫0は「売り切れ」として画面に出る（ビュー側の判断）
  validates :price, presence: true, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validates :stock, presence: true, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
end