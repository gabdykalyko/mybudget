# frozen_string_literal: true

# Serves the built React app (public/index.html) for client-side routes.
class SpaController < ActionController::API
  def index
    index = Rails.public_path.join('index.html')
    return head :not_found unless index.exist?

    send_file index, type: 'text/html; charset=utf-8', disposition: 'inline'
  end
end
