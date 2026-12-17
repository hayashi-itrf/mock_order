# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The code here should be idempotent so that it can be executed at any point in every environment.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).
#
# Example:
#
#   ["Action", "Comedy", "Drama", "Horror"].each do |genre_name|
#     MovieGenre.find_or_create_by!(name: genre_name)
#   end

# デモユーザー（ログイン確認用）
User.find_or_create_by!(email: "demo@example.com") do |u|
  u.name = "デモユーザー"
  u.password = "password123"
  u.password_confirmation = "password123"
end

# ダミー商品
products = [
  { name: "オリジナルTシャツ", description: "ロゴ入りコットンTシャツ", price: 3980, stock: 20 },
  { name: "トートバッグ", description: "A4サイズが入る帆布トート", price: 2480, stock: 15 },
  { name: "マグカップ", description: "陶器製マグカップ 350ml", price: 1580, stock: 30 },
  { name: "ステッカーセット", description: "防水ステッカー 5枚組", price: 580, stock: 100 },
  { name: "パーカー", description: "裏起毛プルオーバーパーカー", price: 6980, stock: 8 },
  { name: "キャップ", description: "刺繍ロゴキャップ", price: 3480, stock: 12 },
  { name: "ノート", description: "A5ドット方眼ノート", price: 780, stock: 50 },
  { name: "ボールペン", description: "ジェルインクボールペン", price: 480, stock: 80 }
]

products.each do |attrs|
  Product.find_or_create_by!(name: attrs[:name]) do |p|
    p.description = attrs[:description]
    p.price = attrs[:price]
    p.stock = attrs[:stock]
  end
end

User.find_or_create_by!(email: "admin@example.com") do |user|
  user.name = "デモ管理者"
  user.password = "password123"
  user.password_confirmation = "password123"
  user.admin = true
end
