class LineWebhooksController < ApplicationController
  skip_before_action :verify_authenticity_token

  def create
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
end
