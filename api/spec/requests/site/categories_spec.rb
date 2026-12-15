# frozen_string_literal: true

require "rails_helper"

# Categories on the site (CategoriesController): only the person's own; a
# default one keeps its name and look; one with operations stays.
RSpec.describe "Site categories", type: :request do
  let(:user) { create(:user) }
  let!(:food) { create(:category, user: user, name: "Еда", category_type: :expense, icon: "utensils") }
  let!(:salary) { create(:category, user: user, name: "Зарплата", category_type: :income, icon: "banknote") }
  let(:stranger_category) { create(:category, user: create(:user), name: "Чужая категория") }

  before { sign_in_on_site(user) }

  describe "GET /categories" do
    it "shows both types with subcategories, and nobody else's" do
      create(:category, user: user, name: "Кофе", parent: food, category_type: :expense)
      stranger_category

      get "/categories"

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Расходы", "Доходы", "Еда", "Кофе", "1 подкатегория", "Зарплата")
      expect(response.body).not_to include("Чужая категория")
    end

    it "opens the income tab on a phone with ?type=income" do
      get "/kk/categories", params: { type: "income" }

      expect(response.body).to include('href="/kk/categories?type=income" aria-current="page"', "Кірістер")
    end
  end

  describe "creating" do
    it "adds a category of the type asked for" do
      get "/categories/new", params: { type: "income" }
      expect(response.body).to include('value="income"', "Новая категория")

      post "/categories", params: { category: { name: " Фриланс ", category_type: "income", color: "#14b8a6", icon: "laptop", parent_id: "" } }

      expect(response).to redirect_to("/categories?type=income")
      expect(user.categories.find_by(name: "Фриланс")).to have_attributes(category_type: "income", color: "#14b8a6", icon: "laptop", parent_id: nil)
    end

    it "adds a subcategory of the parent's type, whatever the form says" do
      get "/categories/new", params: { parent_id: food.id }
      expect(response.body).to include("Добавить подкатегорию", %(<option selected="selected" value="#{food.id}">Еда</option>))

      post "/categories", params: { category: { name: "Кофе", category_type: "income", color: "#14b8a6", icon: "circle", parent_id: food.id } }

      expect(user.categories.find_by(name: "Кофе")).to have_attributes(parent_id: food.id, category_type: "expense")
    end

    it "refuses someone else's category as a parent" do
      post "/categories", params: { category: { name: "Кофе", category_type: "expense", color: "#14b8a6", icon: "circle", parent_id: stranger_category.id } }

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("Выберите из своих")
      expect(response.body).not_to include("Чужая категория")
      expect(user.categories.find_by(name: "Кофе")).to be_nil
    end

    it "refuses a subcategory under a subcategory, in the form" do
      coffee = create(:category, user: user, name: "Кофе", parent: food)

      post "/categories", params: { category: { name: "Латте", category_type: "expense", color: "#14b8a6", icon: "circle", parent_id: coffee.id } }

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("Подкатегория не может быть родительской")
    end
  end

  describe "changing and deleting" do
    it "changes the name, colour and icon, not the parent" do
      patch "/categories/#{food.id}", params: { category: { name: "Еда вне дома", color: "#ef4444", icon: "pizza", parent_id: salary.id } }

      expect(response).to redirect_to("/categories")
      expect(food.reload).to have_attributes(name: "Еда вне дома", color: "#ef4444", icon: "pizza", parent_id: nil)
    end

    it "keeps a default category as it is, but lets it be deleted" do
      food.update!(is_default: true)

      get "/categories/#{food.id}/edit"
      expect(response.body).to include("стандартная категория")
      expect(response.body).not_to include('name="category[name]"')

      patch "/categories/#{food.id}", params: { category: { name: "Другое имя" } }
      expect(food.reload.name).to eq "Еда"

      delete "/categories/#{food.id}"
      expect(Category.exists?(food.id)).to be false
    end

    it "keeps a category whose subcategory has operations, and says why" do
      coffee = create(:category, user: user, name: "Кофе", parent: food)
      create(:transaction, user: user, category: coffee, amount: 1_500)

      delete "/categories/#{food.id}"

      expect(response).to redirect_to("/categories/#{food.id}/edit")
      expect(Category.exists?(food.id)).to be true
      follow_redirect!
      expect(response.body).to include("Нельзя удалить: в этой категории есть операции.")
    end

    it "deletes an unused category with its subcategories" do
      coffee = create(:category, user: user, name: "Кофе", parent: food)

      delete "/categories/#{food.id}"

      expect(response).to redirect_to("/categories")
      expect(Category.exists?(coffee.id)).to be false
    end

    it "does not find someone else's category" do
      get "/categories/#{stranger_category.id}/edit"
      expect(response).to have_http_status(:not_found)

      patch "/categories/#{stranger_category.id}", params: { category: { name: "Моя" } }
      expect(response).to have_http_status(:not_found)

      delete "/categories/#{stranger_category.id}"
      expect(response).to have_http_status(:not_found)
      expect(stranger_category.reload.name).to eq "Чужая категория"
    end
  end
end
