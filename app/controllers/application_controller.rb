class ApplicationController < ActionController::Base
  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  # Changes to the importmap will invalidate the etag for HTML responses
  stale_when_importmap_changes

  # ↑の2つは rails new が入れた初期設定のまま（このアプリで追加したものではない）

  # current_user と logged_in? を、ビュー（ヘッダーの表示切り替えなど）からも使えるようにする宣言
  helper_method :current_user, :logged_in?

  # ログイン中のユーザーを返す（未ログインなら nil）。
  # session[:user_id] は「ログイン時に保存したユーザーID」の置き場所
  def current_user
    # ||= は「まだ取得していなければ取得して覚える」という書き方。
    # 1回のリクエストの中で何度呼ばれても、DBを引くのは最初の1回だけになる
    @current_user ||= User.find_by(id: session[:user_id])

    # ※ find_by は「見つからなければ nil」で、例外にならない（find との違い）。
    #   session が空（id が nil）でも nil が返るので、未ログインでも落ちない
  end

  # ログインしているかどうかを真偽値で返す（current_user が存在すれば true）
  def logged_in?
    current_user.present?
  end

  # 門番：ログインが必要な画面の before_action から呼ばれる。
  # 未ログインならログイン画面へ飛ばし、その時点でアクション本体は実行されない
  def require_login
    return if logged_in?

    redirect_to new_session_path, alert: "ログインしてください"
  end
end