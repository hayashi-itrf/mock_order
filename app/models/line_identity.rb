class LineIdentity < ApplicationRecord
  belongs_to :user

  validates :line_user_id, presence: true, uniqueness: true
end
