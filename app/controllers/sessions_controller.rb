class SessionsController < ApplicationController
  # ログイン画面の表示だけ（中身が空でも、同名のビューが自動で描かれる）
  def new
  end

  # ログインの実行
  def create
    user = User.find_by(email: params[:email])

    # authenticate は has_secure_password が用意した照合メソッド。
    # &. は「user がいなければ（メールアドレス未登録なら）nil のまま進める」書き方で、
    # その場合も else 側（失敗）に入る
    if user&.authenticate(params[:password])
      # ログインの実体はこれ：セッションにユーザーIDを入れる。
      # 以後のリクエストでは ApplicationController#current_user がこれを読む
      session[:user_id] = user.id
      redirect_to products_path, notice: "ログインしました"
    else
      # flash.now は「この画面の表示だけ」のメッセージ。
      # リダイレクトではなく render で再表示するので、通常の flash だと次の画面まで残ってしまう
      flash.now[:alert] = "メールアドレスまたはパスワードが違います"
      render :new, status: :unprocessable_entity
    end
  end

  # ログアウト：セッションからユーザーIDだけを消す
  def destroy
    session.delete(:user_id)
    redirect_to products_path, notice: "ログアウトしました"
  end
end