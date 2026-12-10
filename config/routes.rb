Rails.application.routes.draw do
  devise_for :users, skip: [ :registrations ], controllers: { registrations: "users/registrations" }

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

  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  resources :items, only: [ :show ]
  resource :cart, only: [ :show ]
  resources :cart_items, only: [ :create, :update, :destroy ]
  resource :checkout, only: [ :new, :create ]
  resources :orders, only: [ :index, :show ] do
    member { patch :cancel }
  end

  root "menu#index"
end
