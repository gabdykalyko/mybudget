# frozen_string_literal: true

# Signing in and out on the site.
#
# In: the page runs the Telegram sign-in (STANDARDS §2) in the browser
# (app/javascript/controllers/telegram_login_controller.js) against the API's
# existing endpoints: POST /api/v1/auth/telegram starts it, POST
# /api/v1/auth/telegram/:token/session is polled with the secret and this
# page's CSRF token, and the first poll after "✅" sets the session cookie.
# Nothing in that chain is site-specific; this controller only draws the page.
#
# Out: DELETE /logout ends the Warden session and throws the whole session
# away, CSRF token included.
class SessionsController < SiteController
  layout "bare"
  skip_before_action :require_sign_in

  helper_method :return_path

  # GET /login, /kk/login, /en/login
  def new
    redirect_to return_path if current_user
  end

  # DELETE /logout
  def destroy
    warden.logout(:api_v1_user)
    reset_session
    redirect_to login_path, status: :see_other, notice: t("site.sessions.signed_out")
  end

  private

  # Where to go once signed in: the page that sent the person here, if it is a
  # page of this site, else the home page. Never another host ("//evil",
  # "https://evil"): an open redirect after sign-in is a phishing aid.
  def return_path
    path = params[:return_to].to_s
    return dashboard_path unless path.start_with?("/") && !path.start_with?("//") && !path.include?("\\")

    path
  end
end
