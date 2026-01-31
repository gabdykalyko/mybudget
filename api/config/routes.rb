# frozen_string_literal: true

Rails.application.routes.draw do
  # Health check
  get 'up' => 'rails/health#show', as: :rails_health_check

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

      # Current user
      resource :user, only: [:show, :update]

      # Resources
      resources :categories
      resources :accounts
      resources :transactions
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

      # Exchange rates
      get 'exchange_rates', to: 'exchange_rates#index'
      get 'exchange_rates/convert', to: 'exchange_rates#convert'
    end
  end
end
