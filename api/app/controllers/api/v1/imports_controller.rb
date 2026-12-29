# frozen_string_literal: true

module Api
  module V1
    # What a program with an IntegrationToken may do, and all of it: see the
    # names of the person's accounts and expense categories, the sum of today's
    # expenses, which category its own latest expenses have now, add an expense,
    # and take back one it added a moment ago. No balances, no other history, no
    # income, no changes to anything else.
    #
    # Not BaseController: no session, cookie or JWT signs anyone in here, so
    # there is nothing for a foreign page to forge.
    class ImportsController < ActionController::API
      include ActionController::HttpAuthentication::Token::ControllerMethods

      KEY = /\A[0-9A-Za-z_-]{16,64}\z/
      UNDO_FOR = 10.minutes
      MAX_AGE = 1.year
      RECENT = 50

      rate_limit to: 60, within: 1.minute, scope: "import",
                 with: -> { render json: { error: "Too many requests" }, status: :too_many_requests }
      before_action :authenticate

      rescue_from ActionController::ParameterMissing do
        render json: { errors: [ "expense is missing" ] }, status: :unprocessable_content
      end
      # More digits than the column holds, in the amount or in the new balance.
      rescue_from ActiveRecord::RangeError do
        render json: { errors: [ "amount is too large" ] }, status: :unprocessable_content
      end

      # GET /import
      def show
        render json: {
          currency: "KZT",
          accounts: @user.accounts.order(:name).map { |a| { id: a.id, name: a.name, account_type: a.account_type } },
          categories: @user.categories.expenses.order(:name).map { |c| { id: c.id, name: c.name, parent_id: c.parent_id } },
          today: today,
          recent: recent
        }
      end

      # POST /import/expenses. The key makes a retry safe: the same key again
      # answers with the expense added the first time.
      def create
        input = expense_input
        problem = problem_with(input)
        return render(json: { errors: [ problem ] }, status: :unprocessable_content) if problem

        added = find_added(input[:key])
        return render(json: result(added)) if added

        expense = build(input)
        if expense.save
          render json: result(expense), status: :created
        else
          render json: { errors: expense.errors.full_messages }, status: :unprocessable_content
        end
      rescue ActiveRecord::RecordNotUnique # the same request twice at once
        render json: result(find_added(input[:key]))
      end

      # DELETE /import/expenses/:key. Nothing to take back (never added, or
      # taken back already) is a 404; too late is a 409.
      def destroy
        expense = find_added(params[:key])
        return render(json: { error: "Record not found" }, status: :not_found) unless expense
        return render(json: { error: "Too late to undo" }, status: :conflict) if expense.created_at < UNDO_FOR.ago

        expense.destroy!
        render json: { today: today }
      rescue ActiveRecord::RecordNotFound # taken back by a request a moment before
        render json: { error: "Record not found" }, status: :not_found
      end

      private

      def authenticate
        token = authenticate_with_http_token { |value, _| IntegrationToken.authenticate(value) }
        return render(json: { error: "Unauthorized" }, status: :unauthorized) unless token

        token.touch_last_used
        @user = token.user
      end

      # Only plain values, each named here and assigned by name in build.
      def expense_input
        given = params.require(:expense)
        raise ActionController::ParameterMissing, :expense unless given.is_a?(ActionController::Parameters)

        %i[key account_id category_id amount description date].index_with do |name|
          given[name].to_s.presence if [ String, Integer, Float ].any? { |type| given[name].is_a?(type) }
        end
      end

      def find_added(key)
        @user.transactions.find_by(import_key: key) if key.present?
      end

      def problem_with(input)
        return "key is invalid" unless KEY.match?(input[:key])

        date = Date.iso8601(input[:date].to_s)
        "date is out of range" unless date.between?(MAX_AGE.ago.to_date, Date.current)
      rescue Date::Error
        "date is invalid"
      end

      # The category is looked up among the person's expense categories, so one
      # of income or of someone else is simply absent; the account is checked
      # by the model (OwnedReferences).
      def build(input)
        @user.transactions.build(
          transaction_type: :expense, currency: "KZT", import_key: input[:key],
          amount: input[:amount], transaction_date: input[:date], account_id: input[:account_id],
          category: @user.categories.expenses.find_by(id: input[:category_id]),
          description: input[:description].to_s.delete("\u0000").squish.first(255).presence
        )
      end

      def result(expense)
        { id: expense.id, today: today }
      end

      # A category the person has corrected on the site: the program learns from
      # it. Only expenses that came through here, without sums or descriptions.
      def recent
        @user.transactions.expenses.where.not(import_key: nil).where(created_at: 30.days.ago..)
             .order(id: :desc).limit(RECENT).pluck(:import_key, :category_id)
             .map { |key, category_id| { key: key, category_id: category_id } }
      end

      def today
        @user.transactions.expenses.where(transaction_date: Date.current).sum(:amount).to_f
      end
    end
  end
end
