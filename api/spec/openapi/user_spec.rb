# frozen_string_literal: true

require "swagger_helper"

RSpec.describe "User", type: :request do
  let(:user) { create(:user) }
  let(:Authorization) { auth_headers(user)["Authorization"] }

  path "/user" do
    get "Who is signed in" do
      tags "User"
      operationId "getUser"
      produces "application/json"
      security [ { bearer: [] }, { cookie: [] } ]

      response "200", "the person" do
        schema "$ref" => "#/components/schemas/User"
        run_test!
      end

      response "401", "not signed in" do
        let(:Authorization) { nil }
        run_test!
      end
    end

    patch "Change the name" do
      tags "User"
      operationId "updateUser"
      consumes "application/json"
      produces "application/json"
      security [ { bearer: [] }, { cookie: [] } ]
      parameter name: :body, in: :body, schema: {
        type: :object, additionalProperties: false,
        properties: {
          user: {
            type: :object, additionalProperties: false,
            properties: { name: { type: :string, maxLength: 100 } }
          }
        },
        required: %w[user]
      }

      response "200", "changed" do
        schema "$ref" => "#/components/schemas/User"
        let(:body) { { user: { name: "Айгерим" } } }
        run_test!
      end

      response "422", "no name" do
        schema "$ref" => "#/components/schemas/Errors"
        let(:body) { { user: { name: "" } } }
        run_test!
      end
    end

    delete "Delete the account and everything in it, for good" do
      tags "User"
      operationId "deleteUser"
      security [ { bearer: [] }, { cookie: [] } ]

      response "204", "gone" do
        run_test!
      end
    end
  end

  path "/user/sessions" do
    delete "Sign out everywhere: every session and token of this person, this one too" do
      tags "User"
      operationId "revokeSessions"
      security [ { bearer: [] }, { cookie: [] } ]

      response "204", "every session ended" do
        run_test!
      end

      response "401", "not signed in" do
        let(:Authorization) { nil }
        run_test!
      end
    end
  end
end
