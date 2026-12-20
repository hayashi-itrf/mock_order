class User < ApplicationRecord
  # Railsの言葉（宣言系）：1行で「パスワードは password_digest にハッシュ化して保存し、
  # authenticate で照合できる」ようになる。前提は password_digest カラムと bcrypt
  has_secure_password

  # LINE連携は1人1つまで（アプリ独自の決めごと）。ユーザーを消したら連携情報も一緒に消える
  has_one :line_identity, dependent: :destroy

  # ユーザーを消したら、注文・カート・配信記録も全部一緒に消える
  has_many :orders, dependent: :destroy
  has_many :cart_items, dependent: :destroy
  has_many :deliveries, dependent: :destroy

  validates :name, presence: true

  # メールアドレスは必須で、重複禁止（ログインのID代わりになるため）
  validates :email, presence: true, uniqueness: true

  # セグメント絞り込み：管理画面の「顧客一覧」と「セグメント配信」で共通に使う条件。
  # 一覧で見えている人と配信される人がズレないよう、両方からこのメソッドを呼んでいる。
  # def self.〜 は「クラスメソッド」（User.segment(params) の形で呼ぶ）。
  def self.segment(params)
    # まず全員を取り、関連（LINE連携・注文・注文明細）を includes で先読みしておく。
    # 先読みしないと、後の絞り込みで1人ずつDBへ聞きに行く（N+1）ことになる。並びは id 順
    users = includes(:line_identity, orders: :order_items).order(:id)

    # 条件1：友だち状態が following の人だけ残す（条件の指定が無ければ素通し）
    if params[:friend] == "following"
      # &. は「line_identity が無い人（未連携）では nil のまま進める」書き方。
      # 未連携の人はここで落ちる（nil は "following" と一致しないため）
      users = users.select { |user| user.line_identity&.friend_status == "following" }
    end

    # 条件2：購入回数が指定回数以上の人だけ残す
    if params[:min_orders].present?
      min = params[:min_orders].to_i # フォームの値は文字列で来るので、整数に変換してから比べる
      users = users.select { |user| user.orders.size >= min }
    end

    # 条件3：特定の商品を買ったことがある人だけ残す
    if params[:product_id].present?
      product_id = params[:product_id].to_i
      # その人の注文を1件ずつ、その明細を1件ずつ見て、
      # product_id が一致する明細が1つでもある注文があるかを探す
      users = users.select do |user|
        user.orders.any? do |order|
          order.order_items.any? { |item| item.product_id == product_id }
        end
      end
    end

    # 3条件は「指定が無ければ素通し、あれば select で落とす」の積み重ね。
    # SQL の where ではなく Ruby の select で絞っているのはモック規模の割り切り
    # （本来の規模なら、DB側で絞る方が速い）
    users
  end
end