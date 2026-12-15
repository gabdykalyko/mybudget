# frozen_string_literal: true

require "rails_helper"

RSpec.describe "API categories", type: :request do
  let(:user) { create(:user) }
  let!(:food) { create(:category, user: user, name: "Еда") }
  let!(:cafe) { create(:category, user: user, name: "Кафе", parent: food) }

  it "keeps a category whose subcategory has operations and says so (it used to answer 204 and delete nothing)" do
    create(:transaction, user: user, category: cafe, amount: 100)

    delete "/api/v1/categories/#{food.id}", headers: auth_headers(user)

    expect(response).to have_http_status(:unprocessable_content)
    expect(response.parsed_body).to eq("error" => "Cannot delete category with existing transactions")
    expect(Category.exists?(food.id)).to be true
  end

  it "does not delete someone else's category" do
    delete "/api/v1/categories/#{food.id}", headers: auth_headers(create(:user))

    expect(response).to have_http_status(:not_found)
    expect(Category.exists?(food.id)).to be true
  end
end
