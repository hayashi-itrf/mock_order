class CreateOrders < ActiveRecord::Migration[8.1]
  def change
    create_table :orders do |t|
      t.references :user, null: false, foreign_key: true
      t.string :order_number
      t.integer :total_amount
      t.string :status
      t.datetime :ordered_at
      t.datetime :line_notified_at

      t.timestamps
    end
  end
end
