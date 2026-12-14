# frozen_string_literal: true

# The landing and the privacy policy (PublicController says what the public
# pages are).
class PagesController < PublicController
  # GET /, /kk, /en
  def home
  end

  # GET /privacy, /kk/privacy, /en/privacy. The app links here from sign-in
  # and Settings. The Russian text is the binding one.
  def privacy
  end
end
