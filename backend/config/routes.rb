# These paths are all served under /games; see config.ru.
Rails.application.routes.draw do
  post "api/register", to: "api/registrations#create"
  post "api/login", to: "api/sessions#create"
  post "api/newGame", to: "api/games#create"
  post "api/continue/:round", to: "api/games#continue"
  post "api/move/:move", to: "api/games#move"
  get "api/solve", to: "api/games#solve"
  get "api/now", to: "api/games#show", as: :current_game
  get "api/leaderboard", to: "api/leaderboard#show"
  get "api/health", to: "api/health#show"
  get "login", to: "sessions#new"
  post "login", to: "sessions#create"
  post "logout", to: "sessions#destroy"
  post "auth/google_oauth2", to: "sessions#oauth_unavailable", as: :google_oauth2
  get "auth/google_oauth2/callback", to: "omniauth_callbacks#google_oauth2"
  get "auth/failure", to: "omniauth_callbacks#failure"
  get "register", to: "registrations#new"
  post "register", to: "registrations#create"
  root "games#index", as: :games
  get "leaderboard", to: "leaderboard#show"
  get "settings", to: "settings#show"
  patch "settings", to: "settings#update"
  patch "settings/profile", to: "settings#update_profile"
  get "welcome", to: "sessions#welcome"
  get "health", to: "rails/health#show"
end
