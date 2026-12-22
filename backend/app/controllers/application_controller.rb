class ApplicationController < ActionController::API
  include ActionController::Cookies
  include ActionController::RequestForgeryProtection

  self.forgery_protection_origin_check = true
  protect_from_forgery with: :exception

  rescue_from ActionController::InvalidAuthenticityToken do
    render json: { error: "Invalid security token. Refresh and try again." }, status: :unprocessable_content
  end

  private

  def authentication_session
    @authentication_session ||= AuthenticationSession.lookup(session[:authentication_token])
  end

  def current_user
    authentication_session&.user
  end

  def require_authentication
    render json: { error: "Sign in to continue." }, status: :unauthorized unless current_user
  end

  def require_role(role, message: "You do not have access to this dashboard.")
    return if current_user&.role == role

    render json: { error: message }, status: :forbidden
  end

  def disable_caching
    response.headers["Cache-Control"] = "no-store"
  end
end
