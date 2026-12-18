Rails.application.routes.draw do
  root "products#index"
  resources :products, only: %i[index show]
  resources :users, only: %i[new create]
  resource :session, only: %i[new create destroy]
  resource :mypage, only: %i[show]
  resources :cart_items, only: %i[index create destroy]
  resources :orders, only: %i[index show create]
  resource :line_identity, only: [:destroy]

  get "up" => "rails/health#show", as: :rails_health_check

  get "auth/line", to: "line_auth#start", as: :auth_line
  get "auth/line/callback", to: "line_auth#callback"
  post "auth/line/mini_app", to: "line_auth#mini_app"
  post "line/webhook", to: "line_webhooks#create"

  namespace :admin do
    resources :users, only: [ :index ]
    resources :deliveries, only: [ :create, :index ]
  end
end
