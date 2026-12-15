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

  helper_method :current_user, :return_to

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

  # A page of this site to go back to (?return_to=, a form's hidden field),
  # else the fallback. Never another host ("//evil", "https://evil"): an open
  # redirect is a phishing aid.
  def local_path(value, fallback)
    path = value.to_s
    return fallback unless path.start_with?("/") && !path.start_with?("//") && !path.include?("\\")

    path
  end

  # Where a form goes once it is done: back to the page it was opened from.
  def return_to(fallback = nil)
    local_path(params[:return_to], fallback)
  end

  # "12 500,50" as people type it (spaces, a comma) → "12500.50" for the model.
  def amount_param(value)
    value.to_s.gsub(/[[:space:]]/, "").tr(",", ".").presence
  end

  # An enum's value from a form: one of the names, or the default. A name the
  # model does not know would raise, so it never reaches it.
  def enum_param(value, names, default)
    names.include?(value.to_s) ? value.to_s : default
  end

  # Nobody's money belongs in a search index, signed in or not.
  def keep_out_of_search
    response.headers["X-Robots-Tag"] = "noindex, nofollow"
  end
end
