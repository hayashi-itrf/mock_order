require "net/http"
require "json"

class LineAuthController < ApplicationController
  skip_before_action :verify_authenticity_token, only: :mini_app
  before_action :require_login, except: :mini_app

  def start
    state = SecureRandom.hex(16)
    session[:line_state] = state
    query = URI.encode_www_form(
      response_type: "code",
      client_id: ENV.fetch("LINE_LOGIN_CHANNEL_ID"),
      redirect_uri: callback_url,
      state: state,
      scope: "profile openid"
    )
    redirect_to "https://access.line.me/oauth2/v2.1/authorize?#{query}", allow_other_host: true
  end

  def callback
    if params[:state] != session[:line_state]
      redirect_to mypage_path, alert: "連携に失敗しました（state不一致）"
      return
    end

    token = exchange_code(params[:code])
    profile = fetch_profile(token["access_token"])
    friendship = fetch_friendship(token["access_token"])

    existing = LineIdentity.find_by(line_user_id: profile["userId"])
    if existing && existing.user_id != current_user.id
      redirect_to mypage_path, alert: "このLINEアカウントは既に他の会員に連携されています"
      return
    end

    identity = current_user.line_identity || current_user.build_line_identity
    identity.update!(
      line_user_id: profile["userId"],
      display_name: profile["displayName"],
      friend_status: friendship ? "following" : "not_following",
      linked_at: Time.current
    )

    redirect_to mypage_path, notice: "LINEと連携しました"
  end

  def mini_app
    response = Net::HTTP.post_form(
      URI("https://api.line.me/oauth2/v2.1/verify"),
      { "id_token" => params[:id_token], "client_id" => "2013270772" }
    )
    result = JSON.parse(response.body)
    return render json: { status: "invalid_token" } if result["sub"].blank?

    identity = LineIdentity.find_by(line_user_id: result["sub"])
    if identity.nil?
      render json: { status: "not_linked" }
    elsif session[:user_id] == identity.user_id
      render json: { status: "already_logged_in" }
    else
      session[:user_id] = identity.user_id
      render json: { status: "logged_in" }
    end
  end

  private

  def callback_url
    "#{request.base_url}/auth/line/callback"
  end

  def exchange_code(code)
    uri = URI("https://api.line.me/oauth2/v2.1/token")
    response = Net::HTTP.post_form(uri, {
      grant_type: "authorization_code",
      code: code,
      redirect_uri: callback_url,
      client_id: ENV.fetch("LINE_LOGIN_CHANNEL_ID"),
      client_secret: ENV.fetch("LINE_LOGIN_CHANNEL_SECRET")
    })
    JSON.parse(response.body)
  end

  def fetch_profile(access_token)
    uri = URI("https://api.line.me/v2/profile")
    response = Net::HTTP.start(uri.host, uri.port, use_ssl: true) do |http|
      http.get(uri.path, "Authorization" => "Bearer #{access_token}")
    end
    JSON.parse(response.body)
  end

  def fetch_friendship(access_token)
    uri = URI("https://api.line.me/friendship/v1/status")
    response = Net::HTTP.start(uri.host, uri.port, use_ssl: true) do |http|
      http.get(uri.path, "Authorization" => "Bearer #{access_token}")
    end
    JSON.parse(response.body)["friendFlag"]
  end
end
