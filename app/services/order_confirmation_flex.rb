require "json"

# 注文確認の Flex Message（カード形式）の中身を組み立てる部品。
# 使い方：OrderConfirmationFlex.build(order: 注文, orders_url: 注文履歴のURL) → bubble のハッシュ
# 送信はしない。送るのは LineNotifier の仕事で、ここは「組み立て」だけを担当する
class OrderConfirmationFlex
  def self.build(order:, orders_url:)
    # 明細の行：注文の明細1件ごとに「商品名 × 個数」と「小計」の横並びの箱を作る
    item_rows = order.order_items.map do |item|
      {
        type: "box", layout: "horizontal",
        contents: [
          { type: "text", text: "#{item.product_name} × #{item.quantity}", size: "sm", flex: 5 },
          { type: "text", text: "#{item.unit_price * item.quantity}円", size: "sm", flex: 2, align: "end" }
        ]
      }
    end

    {
      type: "bubble",
      # ヘッダー：緑の帯にタイトル
      header: {
        type: "box", layout: "vertical",
        contents: [
          { type: "text", text: "ご注文ありがとうございます", weight: "bold", color: "#ffffff", size: "md" }
        ],
        backgroundColor: "#06c755", paddingAll: "16px"
      },
      # 本体：注文番号 → 区切り線 → 明細の行 → 区切り線 → 合計
      body: {
        type: "box", layout: "vertical", spacing: "md",
        contents: [
          {
            type: "box", layout: "horizontal",
            contents: [
              { type: "text", text: "注文番号", size: "sm", color: "#888888", flex: 2 },
              { type: "text", text: order.order_number, size: "sm", flex: 5 }
            ]
          },
          { type: "separator" },
          # * は「配列をその場に展開する」書き方。明細の行（複数）を並びの中に溶かし込む
          *item_rows,
          { type: "separator" },
          {
            type: "box", layout: "horizontal",
            contents: [
              { type: "text", text: "合計", weight: "bold", flex: 5 },
              { type: "text", text: "#{order.total_amount}円", weight: "bold", flex: 2, align: "end" }
            ]
          }
        ]
      },
      # フッター：注文履歴へのボタン。
      # URL は呼び出し側から受け取る（ここで固定すると、開発と本番でホストが違う問題が起きる。
      # コールバックURLで踏んだのと同じ話）
      footer: {
        type: "box", layout: "vertical",
        contents: [
          {
            type: "button", style: "link", height: "sm",
            action: { type: "uri", label: "注文履歴を見る", uri: orders_url }
          }
        ]
      }
    }
  end
end