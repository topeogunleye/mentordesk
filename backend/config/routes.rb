Rails.application.routes.draw do
  get "up" => "rails/health#show", as: :rails_health_check

  namespace :api do
    get "health", to: "health#show"
    resource :session, only: %i[show create destroy]
    get "learner/dashboard", to: "dashboards#learner"
    get "mentor/dashboard", to: "dashboards#mentor"
  end
end
