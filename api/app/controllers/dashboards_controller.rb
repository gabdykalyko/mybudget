# frozen_string_literal: true

# The home page after sign-in: the app's «Главная» (Overview), with the
# accounts next to it on a wide screen.
class DashboardsController < SiteController
  # GET /dashboard
  def show
    overview = Overview.new(current_user)
    @balance = overview.balance
    @month = overview.this_month
    @recent = overview.recent_transactions(8)
    @accounts = current_user.accounts.order(:name)
  end
end
