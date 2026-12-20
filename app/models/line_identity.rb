class LineIdentity < ApplicationRecord
  # LINE連携情報は、1人のユーザーに属する（User 側の has_one と対になる宣言）
  belongs_to :user

  # LINEのユーザーIDは必須で、重複禁止（同じLINEアカウントが2人の会員に紐づかないように）
  validates :line_user_id, presence: true, uniqueness: true

  # display_name と friend_status にはバリデーションを入れていない
  # （連携時と Webhook で LINE 側から受け取った値を、そのまま保存するため）
end