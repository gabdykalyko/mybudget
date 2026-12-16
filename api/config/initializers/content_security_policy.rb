# frozen_string_literal: true

# What a page of this site may load and run. The header goes with every
# response (the JSON API's too, where it changes nothing). Everything comes
# from this origin: the stylesheet, the images, Turbo and the Stimulus
# controllers through the import map. The import map's two inline scripts
# carry the request's nonce (importmap-rails adds it); no other inline script
# runs, so an injected one would not.
#
# Styles allow 'unsafe-inline' for the style="" attributes that draw progress
# bars and colours from data (checked to be #rrggbb, IconsHelper), and for the
# style element Turbo's progress bar adds. A nonce in style-src would switch
# that off, so the nonce is for scripts only.
Rails.application.configure do
  config.content_security_policy do |policy|
    policy.default_src :self
    policy.script_src :self
    policy.style_src :self, :unsafe_inline
    policy.img_src :self, :data
    policy.font_src :self, :data
    policy.connect_src :self
    policy.object_src :none
    policy.base_uri :self
    policy.form_action :self
    policy.frame_ancestors :none
  end

  # A fresh nonce per response. Not the session's id (Rails' old default):
  # the header is built for every response, the API's included, and asking
  # for the id would start a session, so the phone and the public pages
  # would get a cookie. Turbo compares and copies scripts without their nonce
  # and gives the ones it adds the page's (csp_meta_tag), so a new nonce per
  # visit is fine.
  config.content_security_policy_nonce_generator = ->(_request) { SecureRandom.base64(16) }
  config.content_security_policy_nonce_directives = %w[script-src]
end
