class ApplicationController < ActionController::API
  respond_to :json

  # Two ways to be signed in (docs/decisions.md, "The web signs in with a
  # cookie, the phone with a token"): the phone app sends a Bearer JWT, the
  # web build under /app carries the Rails session cookie. A cookie rides
  # along on its own, so a request signed in by it has to prove it came from
  # our page with the session's CSRF token (X-CSRF-Token, from GET
  # /api/v1/auth/csrf). A browser never sends a Bearer token on its own, and a
  # request without a signed-in session acts as nobody (it gets its 401), so
  # neither needs one. The one anonymous request that creates a session, the
  # web's sign-in poll, checks the token itself (Auth::TelegramController).
  include ActionController::RequestForgeryProtection
  protect_from_forgery with: :exception, unless: :forgery_harmless?

  rescue_from ActionController::InvalidAuthenticityToken do
    render json: { error: "Invalid CSRF token", code: "invalid_csrf" }, status: :unprocessable_content
  end

  private

  def bearer_request?
    request.authorization.to_s.match?(/\ABearer\s+\S/i)
  end

  # Only the session is asked here, never the JWT strategy: a cookie that
  # holds a user is what makes a request worth forging.
  def forgery_harmless?
    bearer_request? || !warden.authenticated?(:api_v1_user)
  end
end
