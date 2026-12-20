require "net/http"
require "json"

# LINE連携（ログイン連携）と、LINEミニアプリの自動ログインを担当するコントローラ
class LineAuthController < ApplicationController
  # mini_app だけ CSRF検証を外す。IDトークン自体が「本人の証明」になる入口なので、
  # Cookie前提の CSRF トークンは使えない（④-1で実際に422になった箇所）
  skip_before_action :verify_authenticity_token, only: :mini_app

  # mini_app 以外はログイン必須。mini_app は「ログインさせるための入口」なので門番を外す
  # （付けたままだと、未ログインのリクエストがログイン画面のHTMLに飛ばされて失敗した）
  before_action :require_login, except: :mini_app

  # LINE連携の入口：LINEの認可画面へ飛ばす
  def start
    # state は連携用の CSRF 対策。ランダムな値をセッションに保存しておき、
    # コールバックで戻ってきた値と一致するか確かめる
    state = SecureRandom.hex(16)
    session[:line_state] = state

    query = URI.encode_www_form(
      response_type: "code",
      client_id: ENV.fetch("LINE_LOGIN_CHANNEL_ID"), # ENV.fetch は「環境変数が無ければ例外」。黙って nil にならない
      redirect_uri: callback_url,
      state: state,
      scope: "profile openid"
    )

    # allow_other_host: true は「外部サイト（LINE）へのリダイレクトを許可する」指定。
    # Rails の安全装置で、これが無いと自サイト以外への redirect_to は止められる
    redirect_to "https://access.line.me/oauth2/v2.1/authorize?#{query}", allow_other_host: true
  end

  # LINEから戻ってくる先：認可コードをトークンに交換し、プロフィールを取得して連携を作る
  def callback
    # state が一致しなければ、なりすましの可能性があるので中断する
    if params[:state] != session[:line_state]
      redirect_to mypage_path, alert: "連携に失敗しました（state不一致）"
      return
    end

    token = exchange_code(params[:code])
    profile = fetch_profile(token["access_token"])
    friendship = fetch_friendship(token["access_token"])

    # 事前チェック：そのLINEアカウントが「他の会員」に連携済みなら弾く
    # （line_user_id の一意性はモデルでも守っているが、先に確かめた方が丁寧な案内ができる）
    existing = LineIdentity.find_by(line_user_id: profile["userId"])
    if existing && existing.user_id != current_user.id
      redirect_to mypage_path, alert: "このLINEアカウントは既に他の会員に連携されています"
      return
    end

    # 連携レコードが既にあればそれを、無ければ新規に作る（build_line_identity は has_one の相方のメソッド）。
    # どちらでも、最新の内容で更新する
    identity = current_user.line_identity || current_user.build_line_identity
    identity.update!(
      line_user_id: profile["userId"],
      display_name: profile["displayName"],
      friend_status: friendship ? "following" : "not_following", # 友だち状態の初期値は、連携時点の友だち登録状況から決める
      linked_at: Time.current
    )

    redirect_to mypage_path, notice: "LINEと連携しました"
  end

  # ミニアプリ用：LIFFから送られてきたIDトークンを検証し、連携済みなら自動ログインする
  def mini_app
    # IDトークンを LINE の検証APIに投げる（本物かどうかは LINE 側に確かめてもらう）
    response = Net::HTTP.post_form(
      URI("https://api.line.me/oauth2/v2.1/verify"),
      { "id_token" => params[:id_token], "client_id" => "2013270772" } # client_id はミニアプリの本番用チャネルID
    )
    result = JSON.parse(response.body)

    # 検証に失敗した（sub が無い）トークンは弾く
    return render json: { status: "invalid_token" } if result["sub"].blank?

    # 検証済みの sub（= LINEのユーザーID）で、連携レコードを引く
    identity = LineIdentity.find_by(line_user_id: result["sub"])
    if identity.nil?
      # 連携していない人。ミニアプリ側はこの返事を見て「LINE連携がまだありません」と出す
      render json: { status: "not_linked" }
    elsif session[:user_id] == identity.user_id
      # 既にログイン済み。logged_in を返すとミニアプリ側が再読み込みして無限ループになるので、こちらを返す
      render json: { status: "already_logged_in" }
    else
      # ログインの実体は、通常ログインと同じくセッションにユーザーIDを入れること
      session[:user_id] = identity.user_id
      render json: { status: "logged_in" }
    end
  end

  private

  # コールバックURLは「今のリクエストのホスト」から組み立てる。
  # 定数に固定すると、本番から連携しても localhost に飛ばされる事故になる
  # （開発と本番でホストが違うため。実際に踏んだ不具合）
  def callback_url
    "#{request.base_url}/auth/line/callback"
  end

  # 認可コードをアクセストークンに交換する（LINEのトークンAPI）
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

  # アクセストークンで、その人のプロフィール（userId と表示名）を取る
  def fetch_profile(access_token)
    uri = URI("https://api.line.me/v2/profile")
    response = Net::HTTP.start(uri.host, uri.port, use_ssl: true) do |http|
      http.get(uri.path, "Authorization" => "Bearer #{access_token}")
    end
    JSON.parse(response.body)
  end

  # 公式アカウントを友だち追加しているかどうかを取る（friendFlag が本体）
  def fetch_friendship(access_token)
    uri = URI("https://api.line.me/friendship/v1/status")
    response = Net::HTTP.start(uri.host, uri.port, use_ssl: true) do |http|
      http.get(uri.path, "Authorization" => "Bearer #{access_token}")
    end
    JSON.parse(response.body)["friendFlag"]
  end
end