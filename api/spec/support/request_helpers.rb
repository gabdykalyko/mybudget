# frozen_string_literal: true

module RequestHelpers
  def auth_headers(user)
    token = Warden::JWTAuth::UserEncoder.new.call(user, :api_v1_user, nil).first
    { 'Authorization' => "Bearer #{token}" }
  end

  def json_response
    JSON.parse(response.body)
  end
end

RSpec.configure do |config|
  config.include RequestHelpers, type: :request
end

RSpec.configure do |config|
  config.include ActiveSupport::Testing::TimeHelpers
end
