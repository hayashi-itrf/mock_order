require "net/http"
require "json"

# LINEへのプッシュ送信だけを担当する部品（コントローラではない、ただのクラス）。
# 使い方：LineNotifier.push(user: 宛先のUser, text: 本文) → 成功なら true、失敗・未連携なら false
# Delivery（配信記録）は作らない。記録は呼び出し側の仕事と決めている
class LineNotifier
  # def self.〜 はクラスメソッド（インスタンスを作らず LineNotifier.push の形で呼ぶ）
  def self.push(user:, text:)
    identity = user.line_identity

    # 未連携の人には送れないので false を返す
    return false if identity.blank?

    uri = URI("https://api.line.me/v2/bot/message/push")
    response = Net::HTTP.start(uri.host, uri.port, use_ssl: true) do |http|
      request = Net::HTTP::Post.new(uri.path)
      request["Authorization"] = "Bearer #{ENV.fetch('LINE_MESSAGING_ACCESS_TOKEN')}"
      request["Content-Type"] = "application/json"
      request.body = { to: identity.line_user_id, messages: [{ type: "text", text: text }] }.to_json
      http.request(request)
    end

    # 返事は「HTTP 200 かどうか」だけを真偽値にして返す
    response.code == "200"
  end
end