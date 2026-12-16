class LineIdentitiesController < ApplicationController
  def destroy
    current_user.line_identity&.destroy
    redirect_to mypage_path, notice: "LINE連携を解除しました"
  end
end
