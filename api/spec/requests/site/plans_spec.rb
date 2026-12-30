# frozen_string_literal: true

require "rails_helper"

# Budgets, goals and recurring operations on the site: only the person's own,
# with their own categories and accounts.
RSpec.describe "Site budgets, goals and recurring operations", type: :request do
  let(:user) { create(:user) }
  let!(:food) { create(:category, user: user, name: "Продукты") }
  let(:card) { create(:account, user: user, name: "Kaspi Gold") }
  let(:stranger) { create(:user) }
  let(:stranger_category) { create(:category, user: stranger, name: "Чужая категория") }

  before { sign_in_on_site(user) }

  def money(text) = "#{text.tr(" ", " ")} ₸"

  describe "budgets" do
    it "adds a budget, shows its progress, changes and deletes it" do
      create(:transaction, user: user, category: food, amount: 15_000, transaction_date: Date.current)

      post "/budgets", params: { budget: { category_id: food.id, amount: "60 000", period: "monthly", start_date: Date.current.beginning_of_month } }
      expect(response).to redirect_to("/budgets")
      budget = user.budgets.last

      get "/budgets"
      expect(response.body).to include("Продукты", "В месяц", money("15 000"), money("60 000"), "Осталось: #{money("45 000")}")

      patch "/budgets/#{budget.id}", params: { budget: { amount: "10000", period: "weekly" } }
      expect(budget.reload).to have_attributes(amount: 10_000, period: "weekly")

      delete "/budgets/#{budget.id}"
      expect(Budget.exists?(budget.id)).to be false
    end

    it "says how far over an exceeded budget is, with the bar full" do
      budget = create(:budget, user: user, category: food, amount: 30_000, start_date: Date.current.beginning_of_month)
      create(:transaction, user: user, account: card, category: food, amount: 33_191, transaction_date: Date.current)

      get "/budgets"

      expect(response.body).to include("111% использовано", 'aria-valuenow="100"')
      expect(budget.progress_percentage).to eq 100
    end

    it "offers only categories without a budget, and refuses a second one or someone else's" do
      create(:budget, user: user, category: food)
      other = create(:category, user: user, name: "Транспорт")

      get "/budgets/new"
      expect(response.body).to include(%(<option value="#{other.id}">Транспорт</option>))
      expect(response.body).not_to include(%(<option value="#{food.id}">))

      post "/budgets", params: { budget: { category_id: food.id, amount: "1", period: "monthly", start_date: Date.current } }
      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("Для этой категории бюджет уже есть")

      post "/budgets", params: { budget: { category_id: stranger_category.id, amount: "1", period: "monthly", start_date: Date.current } }
      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).not_to include("Чужая категория")
    end

    it "does not find someone else's budget" do
      budget = create(:budget, user: stranger, category: stranger_category)

      get "/budgets/#{budget.id}/edit"
      expect(response).to have_http_status(:not_found)
      delete "/budgets/#{budget.id}"
      expect(response).to have_http_status(:not_found)
      expect(Budget.exists?(budget.id)).to be true
    end
  end

  describe "goals" do
    it "adds a goal, tops it up and shows how far along it is" do
      post "/goals", params: { goal: { name: "Отпуск", target_amount: "900 000", current_amount: "", deadline: Date.current + 30, color: "#0ea5e9", icon: "plane" } }
      expect(response).to redirect_to("/goals")
      goal = user.goals.find_by!(name: "Отпуск")
      expect(goal).to have_attributes(current_amount: 0, icon: "plane")

      post "/goals/#{goal.id}/top_up", params: { amount: "300 000" }
      expect(response).to redirect_to("/goals")
      expect(goal.reload.current_amount).to eq 300_000

      get "/goals"
      expect(response.body).to include("Отпуск", money("300 000"), "из #{money("900 000")}", "Осталось 30 дней")
    end

    it "refuses an empty or negative top-up, and an icon it does not offer" do
      goal = create(:goal, user: user, current_amount: 100)

      post "/goals/#{goal.id}/top_up", params: { amount: "-5" }
      expect(response).to redirect_to("/goals/#{goal.id}/edit")
      expect(goal.reload.current_amount).to eq 100

      patch "/goals/#{goal.id}", params: { goal: { icon: "<script>" } }
      expect(goal.reload.icon).to eq "target"
    end

    it "shows the form's refusals with the saved goal above it" do
      goal = create(:goal, user: user, name: "Подушка", target_amount: 100_000)

      patch "/goals/#{goal.id}", params: { goal: { name: "", target_amount: "" } }

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("Подушка", "Заполните это поле")
    end

    it "does not find someone else's goal" do
      goal = create(:goal, user: stranger, current_amount: 0)

      post "/goals/#{goal.id}/top_up", params: { amount: "1000" }
      expect(response).to have_http_status(:not_found)
      expect(goal.reload.current_amount).to eq 0
    end
  end

  describe "recurring operations" do
    it "adds one, pauses and resumes it, and deletes it" do
      post "/recurring", params: { recurring_transaction: { transaction_type: "expense", amount: "180 000", category_id: food.id, account_id: card.id,
                                                            frequency: "monthly", next_date: Date.current + 3, description: "Аренда" } }
      expect(response).to redirect_to("/recurring")
      item = user.recurring_transactions.last
      expect(item).to have_attributes(amount: 180_000, frequency: "monthly", is_active: true, currency: "KZT")

      get "/kk/recurring"
      expect(response.body).to include("Аренда", "Ай сайын", "Kaspi Gold")

      patch "/recurring/#{item.id}/toggle"
      expect(item.reload.is_active).to be false
      follow_redirect!
      expect(response.body).to include("Приостановлено", "На паузе")

      patch "/recurring/#{item.id}/toggle"
      expect(item.reload.is_active).to be true

      delete "/recurring/#{item.id}"
      expect(RecurringTransaction.exists?(item.id)).to be false
    end

    it "refuses someone else's category or account" do
      post "/recurring", params: { recurring_transaction: { transaction_type: "expense", amount: "1", category_id: stranger_category.id,
                                                            account_id: create(:account, user: stranger).id, frequency: "monthly", next_date: Date.current } }

      expect(response).to have_http_status(:unprocessable_content)
      expect(user.recurring_transactions.count).to eq 0
    end

    it "does not find someone else's recurring operation" do
      item = create(:recurring_transaction, user: stranger, category: stranger_category, is_active: true, next_date: Date.current)

      patch "/recurring/#{item.id}/toggle"
      expect(response).to have_http_status(:not_found)
      expect(item.reload.is_active).to be true
    end
  end
end
