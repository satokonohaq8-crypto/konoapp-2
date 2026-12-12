Rails.application.routes.draw do
  get "search/index"
  devise_for :users

  resources :goals do
    member do
      post :duplicate
      patch :complete
    end
    resources :todos, only: [:create, :edit, :update, :destroy] do
      member do
        patch :toggle
        patch :increment
        patch :decrement
        patch :check_today
        patch :uncheck_today
        patch :move_up
        patch :move_down
      end
    end
    resources :tweets, only: [:create, :edit, :update, :destroy] do
      resource :like, only: [:create, :destroy]
    end
  end

  resources :users, only: [:show] do
    member do
      get :following
      get :followers
    end
  end
  resources :relationships, only: [:create, :destroy]

  # 検索用ルーティング
  get "search", to: "search#index"

  # タイムライン用ルーティング
  get "timeline", to: "timelines#index"

  # ログイン済みユーザーはマイプロジェクト一覧をトップにする
  authenticated :user do
    root "goals#index", as: :authenticated_root
  end

  # 未ログインユーザーにはランディングページ（LP）を表示する
  root "hello#index"
end