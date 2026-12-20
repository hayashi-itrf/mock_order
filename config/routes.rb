# ルーティング：どのURLが、どのコントローラのどのアクションにつながるかの対応表。
# resources / resource / get / post などは全部メソッド呼び出し（Railsの言葉）。
# 塊ごとに「画面系 → ログイン系 → カート・注文 → LINE系 → 管理画面」の順に並べている。

Rails.application.routes.draw do
  # トップページ（/）は商品一覧にする、というアプリ独自の決めごと
  root "products#index"

  # 商品は見るだけ（登録・編集・削除の画面は作らない）ので index と show だけ
  resources :products, only: %i[index show]

  # 会員登録：フォーム表示（new）と登録実行（create）だけ
  resources :users, only: %i[new create]

  # ログイン状態（セッション）は「自分の分が1つだけ」なので単数形の resource。
  # URLに :id が付かない（/session と /session/new になる）
  resource :session, only: %i[new create destroy]

  # マイページも「自分のページは1つだけ」なので単数形。見るだけ
  resource :mypage, only: %i[show]

  # カート：中身の一覧（index）、商品を入れる（create）、1件消す（destroy）。
  # 消す対象を :id で指定するので、こちらは複数形の resources
  resources :cart_items, only: %i[index create destroy]

  # 注文：履歴一覧（index）、詳細（show）、注文確定（create）
  resources :orders, only: %i[index show create]

  # LINE連携も「自分の連携は1つだけ」なので単数形。
  # 連携レコードを作るのはLINE連携の流れ（callback）の中で行うので、ここでは解除（destroy）だけ
  resource :line_identity, only: [:destroy]

  # Render のヘルスチェック用。rails new の初期設定のままで、消すとデプロイの死活確認に困る
  get "up" => "rails/health#show", as: :rails_health_check

  # LINE連携の入口（LINEの認可画面へ飛ばす start へ）。
  # as: :auth_line で、ビューから auth_line_path という名前で呼べるようになる
  get "auth/line", to: "line_auth#start", as: :auth_line

  # LINEから戻ってくる先（コールバック）。トークン交換と連携レコードの作成は callback の中
  get "auth/line/callback", to: "line_auth#callback"

  # ミニアプリ用：LIFFからIDトークンが POST されてくる受け口。
  # ログインさせるための入口なので、コントローラ側で require_login と CSRF検証を外してある
  post "auth/line/mini_app", to: "line_auth#mini_app"

  # LINE公式アカウントの Webhook 受け口（友だち追加・ブロックのイベントが届く）。
  # 本物かどうかの署名検証はコントローラ側（line_webhooks#create）でやっている
  post "line/webhook", to: "line_webhooks#create"

  # 管理画面。namespace にすると3つがまとめて変わる：
  # URL（/admin/...）、コントローラ（Admin::...）、ヘルパー名（admin_...）
  namespace :admin do
    # 顧客一覧だけ（管理画面から顧客を登録・削除する機能は作らない）
    resources :users, only: [:index]

    # セグメント配信の実行（create）と配信履歴（index）
    resources :deliveries, only: [:create, :index]
  end
end