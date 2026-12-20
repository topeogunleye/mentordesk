module Api
  class SessionsController < ApplicationController
    before_action :disable_caching
    rate_limit to: 10, within: 3.minutes, only: :create, with: -> {
      render json: { error: "Too many sign-in attempts. Try again in a few minutes." }, status: :too_many_requests
    }

    def show
      render_session(current_user)
    end

    def create
      email = params[:email]
      password = params[:password]
      user = User.authenticate_by(email: email, password: password) if email.is_a?(String) && password.is_a?(String)

      unless user
        render json: { error: "Email or password is incorrect." }, status: :unauthorized
        return
      end

      token = AuthenticationSession.transaction do
        authentication_session&.destroy!
        AuthenticationSession.issue!(user)
      end
      reset_session
      session[:authentication_token] = token
      render_session(user)
    end

    def destroy
      authentication_session&.destroy!
      reset_session
      render_session(nil)
    end

    private

    def render_session(user)
      render json: {
        user: user&.as_json(only: %i[id name email role]),
        csrf_token: form_authenticity_token
      }
    end
  end
end
