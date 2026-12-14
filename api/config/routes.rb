# frozen_string_literal: true

Rails.application.routes.draw do
  # Health check
  get "up" => "rails/health#show", as: :rails_health_check

  post "telegram/webhook", to: "telegram_webhook#create"

  namespace :api do
    namespace :v1 do
      # Authentication: Telegram only (see auth/telegram below). Devise stays for the JWT
      # session and sign out; password sign in, sign up and reset are gone.
      devise_for :users, path: "auth", skip: [ :sessions, :registrations, :passwords ]
      devise_scope :api_v1_user do
        delete "auth/sign_out", to: "auth/sessions#destroy"
      end

      # Telegram login
      get "auth/telegram/status", to: "auth/telegram#status_info"
      post "auth/telegram", to: "auth/telegram#create"
      get "auth/telegram/:token", to: "auth/telegram#show"
      # The web: the same poll, answered with the session cookie, not a JWT.
      post "auth/telegram/:token/session", to: "auth/telegram#session_poll"
      get "auth/csrf", to: "auth/telegram#csrf"

      # Current user
      resource :user, only: [ :show, :update, :destroy ]

      # Resources
      resources :categories
      resources :accounts
      resources :transactions
      resources :transfers
      resources :budgets
      resources :goals do
        member do
          post :add_amount
        end
      end
      resources :recurring_transactions do
        member do
          post :toggle
        end
      end

      # Analytics
      get "analytics/dashboard", to: "analytics#dashboard"
      get "analytics/by_category", to: "analytics#by_category"
      get "analytics/by_period", to: "analytics#by_period"
      get "analytics/trends", to: "analytics#trends"
      get "analytics/summary", to: "analytics#summary"
    end
  end

  # The public pages (PublicController): Russian at the bare path, Kazakh
  # under /kk, English under /en. The API is under /api, so nothing here
  # shadows it.
  scope "(:locale)", locale: /kk|en/ do
    root "pages#home", as: :home
    get "privacy", to: "pages#privacy", as: :privacy
  end

  # The old React app is built into public/. Any other non-API HTML request gets its index.html,
  # so client-side routes (e.g. /transactions) survive a page reload.
  get "*path", to: "spa#index", constraints: ->(req) { !req.path.start_with?("/api/") && req.format.html? }
end
