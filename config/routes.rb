Rails.application.routes.draw do
  # get "products/index"
  root "products#index"
  resources :products, only: %i[index show]
  resources :users, only: %i[new create]
  resource :session, only: %i[new create destroy]
  resource :mypage, only: %i[show]
  resources :cart_items, only: %i[index create destroy]
  resources :orders, only: %i[index show create]
  resource :line_identity, only: [:destroy]

  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  # Defines the root path route ("/")
  # root "posts#index"
  #
  get "auth/line", to: "line_auth#start", as: :auth_line
  get "auth/line/callback", to: "line_auth#callback"
  post "line/webhook", to: "line_webhooks#create"

  namespace :admin do
    resources :users, only: [ :index ]
    resources :deliveries, only: [ :create ]
    resources :deliveries, only: [ :create, :index ]
  end
end
