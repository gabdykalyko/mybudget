# frozen_string_literal: true

require "rails_helper"

RSpec.describe PruneSignInsJob do
  def login(expires_at)
    TelegramLogin.start!(token: SecureRandom.alphanumeric(32), secret: SecureRandom.alphanumeric(43)).tap do |l|
      l.update_columns(expires_at: expires_at)
    end
  end

  it "deletes sign-ins a day after they ended and tokens past their expiry, nothing newer" do
    old = login(2.days.ago)
    recent = login(1.hour.ago)
    live = login(5.minutes.from_now)
    JwtDenylist.create!(jti: "old", exp: 1.hour.ago)
    JwtDenylist.create!(jti: "live", exp: 1.day.from_now)

    described_class.perform_now

    expect(TelegramLogin.where(id: [ old.id, recent.id, live.id ]).pluck(:id)).to contain_exactly(recent.id, live.id)
    expect(JwtDenylist.pluck(:jti)).to eq([ "live" ])
  end
end
