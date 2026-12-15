class CreateLineIdentities < ActiveRecord::Migration[8.1]
  def change
    create_table :line_identities do |t|
      t.references :user, null: false, foreign_key: true
      t.string :line_user_id
      t.string :display_name
      t.string :friend_status
      t.datetime :linked_at
      t.index :line_user_id, unique: true

      t.timestamps
    end
  end
end
