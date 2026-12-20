# LINE連携の解除だけを担当するコントローラ
class LineIdentitiesController < ApplicationController
  # 門番：連携解除はログイン必須。
  # これが無いと、未ログインで直接叩かれたときに current_user が nil でエラーになっていた
  before_action :require_login

  def destroy
    # &. は「未連携なら（line_identity が nil なら）何もせず進める」書き方
    current_user.line_identity&.destroy
    redirect_to mypage_path, notice: "LINE連携を解除しました"
  end
end