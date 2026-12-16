class LineWebhooksController < ApplicationController
  skip_before_action :verify_authenticity_token

  def create

    body = request.body.read

    unless valid_signature?(body)
      head :bad_request
      return
    end

    events = JSON.parse(request.body.read)["events"] || []

    events.each do |event|
      line_user_id = event.dig("source", "userId")
      next unless line_user_id

      identity = LineIdentity.find_by(line_user_id: line_user_id)
      next unless identity

      case event["type"]
      when "follow"
        identity.update!(friend_status: "following")
      when "unfollow"
        identity.update!(friend_status: "not_following")
      end
    end

    head :ok
  end

  private

  def valid_signature?(body)
    signature = request.headers["X-Line-Signature"]
    return false if signature.blank?

    hash = OpenSSL::HMAC.digest(OpenSSL::Digest::SHA256.new, ENV.fetch("LINE_MESSAGING_CHANNEL_SECRET"), body)
    ActiveSupport::SecurityUtils.secure_compare(Base64.strict_encode64(hash), signature)
  end
end
