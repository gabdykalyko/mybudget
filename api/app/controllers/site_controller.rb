# frozen_string_literal: true

# The site after sign-in (ADR 0002, docs/decisions.md "ADR 0002 applies"):
# server-rendered pages with Turbo, the same templates on a computer and a
# phone. The person is the one the Rails session cookie holds (the same
# session and Warden scope the API's cookie sign-in sets, docs/decisions.md
# "The web signs in with a cookie"); there is no token on the web.
#
# Not ApplicationController: that one is the JSON API (ActionController::API).
# Forms here carry Rails' CSRF token (ActionController::Base's default).
class SiteController < ActionController::Base
  include Localized

  layout "site"
  before_action :require_sign_in
  after_action :keep_out_of_search

  helper_method :current_user

  private

  # Only the session, never a JWT: a browser has no other way in.
  def current_user
    @current_user ||= warden.user(:api_v1_user)
  end

  def require_sign_in
    return if current_user

    # Back to the page asked for; a form sent while signed out starts over.
    redirect_to login_path(return_to: (request.fullpath if request.request_method.in?(%w[GET HEAD])))
  end

  # Nobody's money belongs in a search index, signed in or not.
  def keep_out_of_search
    response.headers["X-Robots-Tag"] = "noindex, nofollow"
  end
end
