Rails.application.routes.draw do
  # confirmable adds /users/confirmation (new, create, show) through devise_for.
  devise_for :users, skip: [ :registrations ],
    controllers: { registrations: "users/registrations", confirmations: "users/confirmations" }

  devise_scope :user do
    get "users/sign_up", to: "users/registrations#new", as: :new_user_registration
    post "users", to: "users/registrations#create", as: :user_registration
    get "users/edit", to: "users/registrations#edit", as: :edit_user_registration
    patch "users", to: "users/registrations#update"
    put "users", to: "users/registrations#update"
  end

  namespace :admin do
    root "dashboard#show"
    resources :categories, except: [ :show ]
    resources :items, except: [ :show, :destroy ] do
      member do
        patch :retire
        patch :restore
      end
    end
    resources :orders, only: [ :index, :show ] do
      member { patch :update_status }
    end
  end

  # Returns 200 when the app boots, for load balancers and uptime monitors.
  get "up" => "rails/health#show", as: :rails_health_check

  resources :items, only: [ :show ]
  resource :cart, only: [ :show ]
  resources :cart_items, only: [ :create, :update, :destroy ]
  resource :checkout, only: [ :new, :create ]
  resources :orders, only: [ :index, :show ] do
    member { patch :cancel }
  end

  root "menu#index"
end
