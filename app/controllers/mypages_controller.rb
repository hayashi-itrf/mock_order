class MypagesController < ApplicationController
  # 門番：show の前に require_login が走り、未ログインならログイン画面へ飛ばされる
  before_action :require_login

  def show
    # マイページは「自分のページ」なので、params から id を取らず current_user をそのまま使う
    @user = current_user
  end
end
