require "net/http"
require "json"

# LINEへのプッシュ送信だけを担当する部品（コントローラではない、ただのクラス）。
# 使い方：LineNotifier.push(user: 宛先のUser, text: 本文) → 成功なら true、失敗・未連携なら false
#         LineNotifier.push_flex(user: 宛先のUser, alt_text: 一覧表示用の代替テキスト, contents: カードの中身) → 同上
# Delivery（配信記録）は作らない。記録は呼び出し側の仕事と決めている
class LineNotifier
  # def self.〜 はクラスメソッド（インスタンスを作らず LineNotifier.push の形で呼ぶ）

  # テキストメッセージを送る
  def self.push(user:, text:)
    deliver(user: user, message: { type: "text", text: text })
  end

  # Flex Message（カード形式）を送る。
  # alt_text は、トーク一覧やスマホの通知欄に出る代替テキスト（カードはそのまま表示できない場所向け）
  def self.push_flex(user:, alt_text:, contents:)
    deliver(user: user, message: { type: "flex", altText: alt_text, contents: contents })
  end

  # 送信の実処理。push と push_flex の違いは「メッセージ1件分のハッシュ」だけなので、
  # 宛先チェックと HTTP 送信はここに共通化した
  def self.deliver(user:, message:)
    identity = user.line_identity

    # 未連携の人には送れないので false を返す
    return false if identity.blank?

    uri = URI("https://api.line.me/v2/bot/message/push")
    response = Net::HTTP.start(uri.host, uri.port, use_ssl: true) do |http|
      request = Net::HTTP::Post.new(uri.path)
      request["Authorization"] = "Bearer #{ENV.fetch('LINE_MESSAGING_ACCESS_TOKEN')}"
      request["Content-Type"] = "application/json"
      request.body = { to: identity.line_user_id, messages: [message] }.to_json
      http.request(request)
    end

    # 返事は「HTTP 200 かどうか」だけを真偽値にして返す
    response.code == "200"
  end

  # deliver は外から直接呼ばせない（入口は push / push_flex の2つだけに揃える）
  private_class_method :deliver
end