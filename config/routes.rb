Rails.application.routes.draw do
  root 'documents#index'
  resources :documents, only: %i[index show new create]
end
