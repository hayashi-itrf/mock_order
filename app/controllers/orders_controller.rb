class OrdersController < ApplicationController
  # 注文まわりは全部ログイン必須
  before_action :require_login

  def index
    # 自分の注文だけを、新しい順に
    @orders = current_user.orders.order(ordered_at: :desc)
  end

  def show
    # current_user.orders の中から探すので、他人の注文の id を指定しても見つからない（404になる）
    @order = current_user.orders.find(params[:id])
  end

  # 注文確定。このアプリで一番大きい処理
  def create
    cart_items = current_user.cart_items.includes(:product)

    # 空のカートでは注文できない
    if cart_items.empty?
      redirect_to cart_items_path, alert: "カートが空です"
      return
    end

    # 在庫仕様④：在庫の最終チェック。カート追加時にも確認しているが、
    # 時間が経って在庫が減っている可能性があるので、確定の直前にもう一度見る。
    # 1件でも不足があれば、注文全体を中止する（部分的に買えるようにはしない）
    insufficient = cart_items.select { |item| item.quantity > item.product.stock }
    if insufficient.any?
      names = insufficient.map { |item| item.product.name }.join("、")
      redirect_to cart_items_path, alert: "#{names}の在庫が不足しています"
      return
    end

    # order はトランザクションの外（LINE通知とリダイレクト）でも使うので、先に宣言しておく
    order = nil

    # トランザクション：中の処理は「全部成功か、全部無かったこと（巻き戻し）か」のどちらか。
    # 注文・明細・在庫・カートが中途半端な状態で残らないようにするための仕組み
    ActiveRecord::Base.transaction do
      total = cart_items.sum { |item| item.product.price * item.quantity }

      # 注文番号（MO-＋日時）はここで作っている（モデル側は重複チェックだけ）
      order = current_user.orders.create!(
        order_number: "MO-#{Time.current.strftime('%Y%m%d%H%M%S')}",
        total_amount: total,
        status: "ordered",
        ordered_at: Time.current
      )

      cart_items.each do |item|
        # 明細には、注文時点の商品名と価格をコピーして持たせる（スナップショット）
        order.order_items.create!(
          product: item.product,
          product_name: item.product.name,
          unit_price: item.product.price,
          quantity: item.quantity
        )

        # 在庫が減るのはこのタイミング（注文確定時）だけ、というのが決めた仕様
        item.product.update!(stock: item.product.stock - item.quantity)
      end

      # 買い終わったのでカートを空にする
      current_user.cart_items.destroy_all
    end

    # LINE通知はトランザクションの「外」で送る。
    # 注文（DB）は確定済みで、通知に失敗しても注文まで巻き戻さないため
    if current_user.line_identity.present?
      # カードの中身はステップ2の部品に組み立てさせる。
      # orders_url は「今アクセスされているホスト」で組み立てられるURL
      # （開発なら localhost、本番なら mock-order.onrender.com）。
      # ホストを固定で書かないのは、コールバックURLで踏んだのと同じ理由
      contents = OrderConfirmationFlex.build(order: order, orders_url: orders_url)

      # 配信記録は「pending（未送信）」で先に作り、送信結果で更新する
      delivery = order.deliveries.create!(user: current_user, kind: "order_confirmation", status: "pending")

      # 実際の送信は LineNotifier に任せる（あちらは Delivery を作らない。記録は呼び出し側の仕事）。
      # alt_text はトーク一覧やスマホの通知欄に出る代替テキスト
      if LineNotifier.push_flex(user: current_user,
                                alt_text: "ご注文ありがとうございます（注文番号：#{order.order_number}）",
                                contents: contents)
        delivery.update!(status: "sent", sent_at: Time.current)
        order.update!(line_notified_at: Time.current)
      else
        delivery.update!(status: "failed")
      end
    end

    redirect_to order_path(order), notice: "注文が完了しました"
  end
end
