class UsersController < ApplicationController
  # 会員登録フォームの表示。空の User を作ってフォームに渡す
  def new
    @user = User.new
  end

  # 登録の実行。フォームの値は user_params 経由でのみ受け取る
  def create
    @user = User.new(user_params)
    if @user.save
      redirect_to products_path, notice: "会員登録が完了しました"
    else
      # 保存に失敗したら、入力内容とエラーを残したままフォームを再表示する。
      # status: :unprocessable_entity は「入力不備」を表す 422
      render :new, status: :unprocessable_entity
    end
  end

  private

  # ストロングパラメータ：フォームから受け取ってよい項目を限定する門番。
  # require で「user という箱ごと来ていること」を必須にし、
  # permit で箱の中から許可する項目だけを通す。
  # ここに無い項目（例：admin フラグ）は、細工したリクエストでも入り込めない
  def user_params
    params.require(:user).permit(:name, :email, :password, :password_confirmation)
  end
end