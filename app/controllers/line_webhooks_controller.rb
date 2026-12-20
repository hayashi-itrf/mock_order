# LINE公式アカウントの Webhook 受け口：友だち追加・ブロックのイベントを受けて、
# 連携レコードの friend_status を追従させる
class LineWebhooksController < ApplicationController
  # LINEのサーバーから直接 POST されるので、Rails の CSRF トークンは来ない。
  # その代わり、下の署名検証が「本当にLINEからか」の門番になる
  skip_before_action :verify_authenticity_token

  def create

    body = request.body.read

    # 署名が合わなければ、LINE以外からのリクエストとして 400 で返す
    unless valid_signature?(body)
      head :bad_request
      return
    end

    # 署名検証に使った body（リクエスト全文の文字列）を、そのまま JSON として読み解く
    events = JSON.parse(body)["events"] || []

    events.each do |event|
      line_user_id = event.dig("source", "userId")
      next unless line_user_id

      # 連携していない人のイベントは対象外（レコードが無ければ何もしない）
      identity = LineIdentity.find_by(line_user_id: line_user_id)
      next unless identity

      case event["type"]
      when "follow" # 友だち追加（ブロック解除も含む）
        identity.update!(friend_status: "following")
      when "unfollow" # ブロック
        identity.update!(friend_status: "not_following")
      end
      # follow / unfollow 以外のイベント（メッセージ受信など）は今は扱わない
    end

    head :ok
  end

  private

  # 署名検証：チャネルシークレットで本文の HMAC-SHA256 を計算し、
  # ヘッダーの X-Line-Signature と一致するか確かめる
  def valid_signature?(body)
    signature = request.headers["X-Line-Signature"]
    return false if signature.blank?

    hash = OpenSSL::HMAC.digest(OpenSSL::Digest::SHA256.new, ENV.fetch("LINE_MESSAGING_CHANNEL_SECRET"), body)

    # secure_compare は、普通の == より安全な比較（タイミング攻撃への配慮）
    ActiveSupport::SecurityUtils.secure_compare(Base64.strict_encode64(hash), signature)
  end
end