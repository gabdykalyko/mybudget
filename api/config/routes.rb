# frozen_string_literal: true

Rails.application.routes.draw do
  # Health check
  get 'up' => 'rails/health#show', as: :rails_health_check

  post 'telegram/webhook', to: 'telegram_webhook#create'

  namespace :api do
    namespace :v1 do
      # Authentication
      devise_for :users,
                 path: 'auth',
                 path_names: {
                   sign_in: 'sign_in',
                   sign_out: 'sign_out',
                   registration: 'sign_up'
                 },
                 controllers: {
                   sessions: 'api/v1/auth/sessions',
                   registrations: 'api/v1/auth/registrations'
                 }

      # Telegram login (public) and linking (signed in)
      get 'auth/telegram/status', to: 'auth/telegram#status_info'
      post 'auth/telegram', to: 'auth/telegram#create'
      get 'auth/telegram/:token', to: 'auth/telegram#show'
      resource :telegram_link, only: [:create, :destroy], path: 'user/telegram'

      # Current user
      resource :user, only: [:show, :update]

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
      get 'analytics/dashboard', to: 'analytics#dashboard'
      get 'analytics/by_category', to: 'analytics#by_category'
      get 'analytics/by_period', to: 'analytics#by_period'
      get 'analytics/trends', to: 'analytics#trends'
      get 'analytics/summary', to: 'analytics#summary'
    end
  end

  # The React app is built into public/. Any other non-API HTML request gets its index.html,
  # so client-side routes (e.g. /transactions) survive a page reload.
  get '*path', to: 'spa#index', constraints: ->(req) { !req.path.start_with?('/api/') && req.format.html? }
  root 'spa#index'
end
