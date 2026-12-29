# frozen_string_literal: true

require "rails_helper"
require "rake"

RSpec.describe "integration_tokens tasks" do
  before(:all) { Rails.application.load_tasks if Rake::Task.tasks.none? { |t| t.name == "integration_tokens:add" } }

  let(:digest) { "a" * 64 }

  def run(name, *args)
    task = Rake::Task["integration_tokens:#{name}"]
    task.reenable
    task.invoke(*args)
  end

  it "adds a key for the person with that Telegram username, and revokes it" do
    user = create(:user, telegram_username: "Aigerim")
    create(:user)

    expect { run(:add, "@aigerim", "Watch", digest) }.to output(/Added key/).to_stdout
    token = user.integration_tokens.sole
    expect(token).to have_attributes(name: "Watch", token_digest: digest, revoked_at: nil)

    expect { run(:revoke, token.id) }.to output(/Revoked/).to_stdout
    expect { run(:list) }.to output(/Watch: user #{user.id}, revoked/).to_stdout
  end

  it "refuses an unknown person, two with one name, and a digest that is none" do
    create(:user, telegram_username: "one")
    create_list(:user, 2, telegram_username: "two")

    [ [ "nobody", "W", digest ], [ "two", "W", digest ], [ "", "W", digest ], [ "one", "W", "budget_import_x" ] ].each do |args|
      expect { expect { run(:add, *args) }.to raise_error(SystemExit) }.to output.to_stderr
    end
    expect(IntegrationToken.count).to eq(0)
  end
end
