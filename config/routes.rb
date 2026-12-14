Rails.application.routes.draw do
  resources :lessons, only: [ :new, :create, :show, :destroy ] do
    member do
      post :translate
    end
  end

  resources :saved_words, only: [ :index, :create, :destroy ] do
    member do
      patch :review
    end
  end

  root "home#index"
  get "up" => "rails/health#show", as: :rails_health_check
end
