# frozen_string_literal: true

Rails.application.routes.draw do
  # Health check
  get "up" => "rails/health#show", as: :rails_health_check

  post "telegram/webhook", to: "telegram_webhook#create"

  # Links to /app/... open the installed app (AppLinksController).
  get ".well-known/apple-app-site-association", to: "app_links#apple", format: false
  get ".well-known/assetlinks.json", to: "app_links#android", format: false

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
      resource :user, only: [ :show, :update, :destroy ] do
        # Ends every session of this person, on every device (this one too).
        delete :sessions, action: :revoke_sessions
      end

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

      # Adding expenses with an IntegrationToken, for programs, not for the clients.
      get "import", to: "imports#show"
      post "import/expenses", to: "imports#create"
      delete "import/expenses/:key", to: "imports#destroy"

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

    # The site after sign-in (ADR 0002, SiteController): the same three
    # languages, the same paths the old React client had.
    get "login", to: "sessions#new", as: :login
    delete "logout", to: "sessions#destroy", as: :logout
    get "register", to: redirect(status: 301) { |params, _request| params[:locale] ? "/#{params[:locale]}/login" : "/login" }
    get "dashboard", to: "dashboards#show", as: :dashboard
    get "more", to: "more#show", as: :more
    # Listed in full: an API-only app leaves out new and edit by default.
    resources :transactions, only: %i[index new create edit update destroy]
    resources :transfers, only: %i[new create]
    resources :accounts, only: %i[index new create edit update destroy]
    resources :categories, only: %i[index new create edit update destroy]
    get "analytics", to: "analytics#show", as: :analytics
    resources :budgets, only: %i[index new create edit update destroy]
    resources :goals, only: %i[index new create edit update destroy] do
      post :top_up, on: :member
    end
    resources :recurring, controller: "recurring_transactions", as: :recurring_transactions,
                          only: %i[index new create edit update destroy] do
      patch :toggle, on: :member
    end
    get "settings", to: "settings#show", as: :settings
    patch "settings", to: "settings#update"
    delete "settings/account", to: "settings#erase", as: :settings_account
    delete "settings/sessions", to: "settings#revoke_sessions", as: :settings_sessions
  end

  # The old React client's addresses (web/src/App.tsx until December 2026)
  # are all site pages now: /login, /register (301 to /login), /dashboard,
  # /transactions, /accounts, /categories, /analytics, /settings.

  # The Expo app's web build (/app, until ADR 0002): each of its addresses
  # answers 301 with the site's page for the same screen (lib/app_addresses.rb).
  get "app(/*rest)", format: false,
                     to: redirect(status: 301) { |params, request| AppAddresses.site_path(params[:rest], request.query_string) }
end
