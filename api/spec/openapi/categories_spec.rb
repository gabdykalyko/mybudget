# frozen_string_literal: true

require "swagger_helper"

RSpec.describe "Categories", type: :request do
  let(:user) { create(:user) }
  let(:Authorization) { auth_headers(user)["Authorization"] }
  let!(:food) { create(:category, user: user, name: "Еда", icon: "utensils") }
  let!(:cafe) { create(:category, user: user, name: "Кафе", parent: food) }

  path "/categories" do
    get "The person's categories, with their subcategories" do
      tags "Categories"
      operationId "listCategories"
      produces "application/json"
      security [ { bearer: [] }, { cookie: [] } ]
      parameter name: :type, in: :query, schema: { type: :string, enum: %w[expense income] }, required: false

      response "200", "top-level categories, each with its subcategories" do
        schema type: :array, items: { "$ref" => "#/components/schemas/Category" }
        let(:type) { "expense" }
        run_test! do
          body = JSON.parse(response.body)
          expect(body.map { |c| c["name"] }).to eq [ "Еда" ]
          expect(body.first["subcategories"].map { |c| c["name"] }).to eq [ "Кафе" ]
        end
      end
    end

    post "Add a category or a subcategory" do
      tags "Categories"
      operationId "createCategory"
      consumes "application/json"
      produces "application/json"
      security [ { bearer: [] }, { cookie: [] } ]
      parameter name: :body, in: :body, schema: {
        type: :object, additionalProperties: false,
        properties: { category: { "$ref" => "#/components/schemas/CategoryInput" } }, required: %w[category]
      }

      response "201", "added" do
        schema "$ref" => "#/components/schemas/Category"
        let(:body) { { category: { name: "Кофе", category_type: "expense", color: "#8b5cf6", icon: "circle", parent_id: food.id } } }
        run_test!
      end

      response "422", "invalid" do
        schema "$ref" => "#/components/schemas/Errors"
        let(:body) { { category: { name: "", category_type: "expense", color: "#8b5cf6", icon: "circle" } } }
        run_test!
      end
    end
  end

  path "/categories/{id}" do
    parameter name: :id, in: :path, schema: { type: :integer }
    let(:id) { cafe.id }

    patch "Change a category" do
      tags "Categories"
      operationId "updateCategory"
      consumes "application/json"
      produces "application/json"
      security [ { bearer: [] }, { cookie: [] } ]
      parameter name: :body, in: :body, schema: {
        type: :object, additionalProperties: false,
        properties: { category: { "$ref" => "#/components/schemas/CategoryInput" } }, required: %w[category]
      }

      response "200", "changed" do
        schema "$ref" => "#/components/schemas/Category"
        let(:body) { { category: { name: "Кофейни", color: "#14b8a6" } } }
        run_test!
      end
    end

    delete "Delete a category" do
      tags "Categories"
      operationId "deleteCategory"
      produces "application/json"
      security [ { bearer: [] }, { cookie: [] } ]

      response "204", "deleted, with its subcategories" do
        run_test!
      end

      response "422", "it has operations" do
        schema "$ref" => "#/components/schemas/Error"
        before { create(:transaction, user: user, category: cafe) }
        run_test!
      end
    end
  end
end
