# frozen_string_literal: true

# Settings on the site (the app's «Настройки»): the language (the address
# carries it), the profile (the Telegram account is read-only, the name can
# change), the currency, signing out (here or everywhere), and deleting
# the account with
# everything in it.
class SettingsController < SiteController
  # GET /settings
  def show
    @user = current_user
  end

  # PATCH /settings: the name.
  def update
    @user = current_user
    if @user.update(name: params.dig(:user, :name).to_s.strip)
      redirect_to settings_path, notice: t("app.settings.nameSaved"), status: :see_other
    else
      render :show, status: :unprocessable_content
    end
  end

  # DELETE /settings/sessions: signs this person out on every device, the
  # site's other browsers and the app included (User#revoke_sessions!).
  def revoke_sessions
    current_user.revoke_sessions!
    warden.logout(:api_v1_user)
    reset_session
    redirect_to login_path, notice: t("site.sessions.signed_out_everywhere"), status: :see_other
  end

  # DELETE /settings/account: the account and all its data, for good
  # (User#erase!, as the API's DELETE /user), then the session goes too.
  def erase
    current_user.erase!
    warden.logout(:api_v1_user)
    reset_session
    redirect_to login_path, notice: t("site.settings.erased"), status: :see_other
  end
end
