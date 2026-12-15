require "net/http"
require "json"

class LineNotifier
  def self.push(user:, text:)
    identity = user.line_identity
    return false if identity.blank?

    uri = URI("https://api.line.me/v2/bot/message/push")
    response = Net::HTTP.start(uri.host, uri.port, use_ssl: true) do |http|
      request = Net::HTTP::Post.new(uri.path)
      request["Authorization"] = "Bearer #{ENV.fetch('LINE_MESSAGING_ACCESS_TOKEN')}"
      request["Content-Type"] = "application/json"
      request.body = { to: identity.line_user_id, messages: [{ type: "text", text: text}]}.to_json
      http.request(request)
    end
    response.code == "200"
  end
end
