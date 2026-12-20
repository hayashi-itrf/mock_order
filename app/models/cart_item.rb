class CartItem < ApplicationRecord
  # カートの1行は「誰のカートか」と「どの商品か」の両方に属する（Railsの言葉：belongs_to）
  belongs_to :user
  belongs_to :product

  # 個数は必須で、1以上の整数だけ（0・マイナス・小数・文字は弾く）
  validates :quantity, presence: true, numericality: { only_integer: true, greater_than: 0 }
end