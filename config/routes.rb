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

  # Actions beyond the standard seven are modelled as their own small nested resources
  # (retire = create a retirement, restore = destroy it), so every controller stays RESTful.
  namespace :admin do
    root "dashboard#show"
    resources :categories, except: [ :show ]
    resources :items, except: [ :show, :destroy ] do
      resource :retirement, only: [ :create, :destroy ], module: :items
    end
    resources :orders, only: [ :index, :show ] do
      resource :status, only: :update, module: :orders
    end
  end

  # Returns 200 when the app boots, for load balancers and uptime monitors.
  get "up" => "rails/health#show", as: :rails_health_check

  resources :items, only: [ :show ]
  resource :cart, only: [ :show ]
  resources :cart_items, only: [ :create, :update, :destroy ]
  resource :checkout, only: [ :new, :create ]
  resources :orders, only: [ :index, :show ] do
    resource :cancellation, only: :create, module: :orders
  end

  root "menu#index"
end
