# frozen_string_literal: true

# Categories on the site (the app's «Категории»): expense and income, each
# top-level category with its subcategories; adding one (under a parent),
# changing and deleting it. A default category (is_default) keeps its name
# and look; one with operations stays (the model refuses to delete it).
class CategoriesController < SiteController
  TYPES = Category.category_types.keys.freeze

  before_action :set_category, only: %i[edit update destroy]

  # GET /categories?type=income (the type is the phone's tab)
  def index
    @type = enum_param(params[:type], TYPES, "expense")
    @categories = current_user.categories.top_level.includes(:subcategories).order(:name).group_by(&:category_type)
  end

  # GET /categories/new?type=income&parent_id=1
  def new
    parent = current_user.categories.top_level.find_by(id: params[:parent_id])
    type = parent&.category_type || enum_param(params[:type], TYPES, "expense")
    @category = current_user.categories.build(category_type: type, parent: parent,
                                              color: parent&.color || helpers.swatches[8], icon: parent&.icon || "circle")
    set_parents
  end

  # POST /categories
  def create
    @category = current_user.categories.build(category_params)
    @category.category_type = enum_param(params.dig(:category, :category_type), TYPES, "expense")
    # A subcategory is the parent's type (the model checks it too).
    @category.category_type = @category.parent.category_type if @category.parent&.user_id == current_user.id

    if @category.save
      redirect_to categories_path(type: type_param(@category)), notice: t("app.categories.created"), status: :see_other
    else
      set_parents
      render :new, status: :unprocessable_content
    end
  end

  # GET /categories/:id/edit
  def edit; end

  # PATCH /categories/:id: name, colour and icon; a default one keeps them.
  def update
    return redirect_to(edit_category_path(@category), status: :see_other) if @category.is_default?

    if @category.update(category_params.except(:parent_id))
      redirect_to categories_path(type: type_param(@category)), notice: t("app.categories.saved"), status: :see_other
    else
      render :edit, status: :unprocessable_content
    end
  end

  # DELETE /categories/:id
  def destroy
    if @category.destroy
      redirect_to categories_path(type: type_param(@category)), notice: t("app.categories.deleted"), status: :see_other
    else
      redirect_to edit_category_path(@category), alert: t("app.categories.hasTransactions"), status: :see_other
    end
  end

  private

  def set_category
    @category = current_user.categories.find(params[:id])
  end

  def set_parents
    @parents = current_user.categories.top_level.order(:name).group_by(&:category_type)
  end

  def type_param(category)
    category.income? ? "income" : nil
  end

  def category_params
    permitted = params.expect(category: %i[name color icon parent_id])
    permitted[:name] = permitted[:name].to_s.strip if permitted.key?(:name)
    permitted[:parent_id] = permitted[:parent_id].presence if permitted.key?(:parent_id)
    permitted
  end
end
