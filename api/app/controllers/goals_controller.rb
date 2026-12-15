# frozen_string_literal: true

# Goals on the site: what the person saves towards, how far along it is, and
# topping it up. Only the person's own goals.
class GoalsController < SiteController
  before_action :set_goal, only: %i[edit update destroy top_up]

  # GET /goals: the ones still going first, then the reached ones.
  def index
    @goals = current_user.goals.order(Arel.sql("current_amount >= target_amount"), :deadline, :created_at)
  end

  # GET /goals/new
  def new
    @goal = current_user.goals.build(color: helpers.swatches[9], icon: "target", target_amount: nil, current_amount: nil)
  end

  # POST /goals
  def create
    @goal = current_user.goals.build(goal_params.merge(currency: "KZT"))

    if @goal.save
      redirect_to goals_path, notice: t("app.goals.created"), status: :see_other
    else
      render :new, status: :unprocessable_content
    end
  end

  # GET /goals/:id/edit
  def edit; end

  # PATCH /goals/:id
  def update
    if @goal.update(goal_params)
      redirect_to goals_path, notice: t("app.goals.saved"), status: :see_other
    else
      render :edit, status: :unprocessable_content
    end
  end

  # DELETE /goals/:id
  def destroy
    @goal.destroy!
    redirect_to goals_path, notice: t("app.goals.deleted"), status: :see_other
  end

  # POST /goals/:id/top_up: adds to what is saved (the API's add_amount).
  def top_up
    amount = amount_param(params[:amount]).to_d
    return redirect_to(edit_goal_path(@goal), alert: t("app.transfer.invalidAmount"), status: :see_other) unless amount.positive?

    @goal.add_amount!(amount)
    redirect_to goals_path, notice: t("app.goals.toppedUp"), status: :see_other
  end

  private

  def set_goal
    @goal = current_user.goals.find(params[:id])
    @saved_goal = @goal.dup # what the card shows while the form is being corrected
  end

  # Amounts as people type them; an empty "already saved" is 0.
  def goal_params
    permitted = params.expect(goal: %i[name target_amount current_amount deadline color icon])
    permitted[:name] = permitted[:name].to_s.strip if permitted.key?(:name)
    permitted[:target_amount] = amount_param(permitted[:target_amount]) if permitted.key?(:target_amount)
    permitted[:current_amount] = amount_param(permitted[:current_amount]) || "0" if permitted.key?(:current_amount)
    permitted[:icon] = permitted[:icon].presence_in(FormsHelper::GOAL_ICONS) || "target" if permitted.key?(:icon)
    permitted
  end
end
