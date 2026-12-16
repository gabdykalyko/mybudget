# frozen_string_literal: true

# A cookie session lasts at most config.x.session_lifetime from its sign-in, however
# often it is used. The cookie's own expire_after (config/application.rb)
# slides forward with every request, so without this a copied cookie would
# work for as long as someone kept using it. The sign-in time is kept in the
# session (Warden's per-scope hash, cleared on sign-out); the app's JWT is
# not a session (store: false) and has its own 7 days.
Rails.application.config.x.session_lifetime = 30.days

Warden::Manager.after_set_user(scope: :api_v1_user) do |user, warden, opts|
  # No session to keep it in: a JWT (store: false), or Devise's test sign_in,
  # which runs in Warden's middleware before the cookie session exists.
  next if opts[:store] == false || warden.env["rack.session"].nil?

  session = warden.session(:api_v1_user)
  if opts[:event] == :fetch
    signed_in_at = session["signed_in_at"]
    if signed_in_at.nil?
      # Sessions begun before this check: their 30 days start now.
      session["signed_in_at"] = Time.current.to_i
    elsif Time.zone.at(signed_in_at) < Rails.application.config.x.session_lifetime.ago
      warden.logout(:api_v1_user)
    end
  else
    session["signed_in_at"] = Time.current.to_i
  end
end
