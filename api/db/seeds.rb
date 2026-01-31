# frozen_string_literal: true

puts 'Creating test user...'

user = User.find_or_create_by!(email: 'test@example.com') do |u|
  u.password = 'password123'
  u.password_confirmation = 'password123'
  u.name = 'Test User'
  u.default_currency = 'KZT'
end

puts "User created: #{user.email}"

# Create default categories for user
if user.categories.empty?
  puts 'Creating default categories...'
  Category.create_defaults_for_user(user)
  puts "Created #{user.categories.count} categories"
end

# Create sample accounts
if user.accounts.empty?
  puts 'Creating sample accounts...'

  user.accounts.create!(
    name: 'Наличные',
    account_type: :cash,
    balance: 50_000,
    currency: 'KZT',
    color: '#22c55e',
    icon: 'banknote'
  )

  user.accounts.create!(
    name: 'Kaspi Gold',
    account_type: :card,
    balance: 250_000,
    currency: 'KZT',
    color: '#ef4444',
    icon: 'credit-card'
  )

  user.accounts.create!(
    name: 'Накопления',
    account_type: :savings,
    balance: 500_000,
    currency: 'KZT',
    color: '#6366f1',
    icon: 'piggy-bank'
  )

  user.accounts.create!(
    name: 'USD Account',
    account_type: :card,
    balance: 500,
    currency: 'USD',
    color: '#0ea5e9',
    icon: 'dollar-sign'
  )

  puts "Created #{user.accounts.count} accounts"
end

# Create sample transactions
if user.transactions.empty?
  puts 'Creating sample transactions...'

  expense_categories = user.categories.expenses
  income_categories = user.categories.incomes

  # Last 30 days of transactions
  30.times do |i|
    date = i.days.ago.to_date

    # Random expenses (1-3 per day)
    rand(1..3).times do
      category = expense_categories.sample
      user.transactions.create!(
        category: category,
        transaction_type: :expense,
        amount: rand(500..15_000),
        currency: 'KZT',
        description: "#{category.name} expense",
        transaction_date: date
      )
    end

    # Random income (every 5 days average)
    if rand(5) == 0
      category = income_categories.sample
      user.transactions.create!(
        category: category,
        transaction_type: :income,
        amount: rand(50_000..200_000),
        currency: 'KZT',
        description: "#{category.name} income",
        transaction_date: date
      )
    end
  end

  puts "Created #{user.transactions.count} transactions"
end

# Create sample budgets
if user.budgets.empty?
  puts 'Creating sample budgets...'

  food_category = user.categories.expenses.find_by(name: 'Еда и рестораны')
  transport_category = user.categories.expenses.find_by(name: 'Транспорт')
  entertainment_category = user.categories.expenses.find_by(name: 'Развлечения')

  [
    { category: food_category, amount: 100_000 },
    { category: transport_category, amount: 30_000 },
    { category: entertainment_category, amount: 50_000 }
  ].each do |budget_data|
    next unless budget_data[:category]

    user.budgets.create!(
      category: budget_data[:category],
      amount: budget_data[:amount],
      currency: 'KZT',
      period: :monthly,
      start_date: Date.current.beginning_of_month
    )
  end

  puts "Created #{user.budgets.count} budgets"
end

# Create sample goals
if user.goals.empty?
  puts 'Creating sample goals...'

  user.goals.create!(
    name: 'Отпуск в Турции',
    target_amount: 500_000,
    current_amount: 125_000,
    currency: 'KZT',
    deadline: 3.months.from_now.to_date,
    color: '#0ea5e9',
    icon: 'plane'
  )

  user.goals.create!(
    name: 'Новый MacBook',
    target_amount: 800_000,
    current_amount: 320_000,
    currency: 'KZT',
    deadline: 6.months.from_now.to_date,
    color: '#6366f1',
    icon: 'laptop'
  )

  user.goals.create!(
    name: 'Emergency Fund',
    target_amount: 2000,
    current_amount: 800,
    currency: 'USD',
    deadline: nil,
    color: '#22c55e',
    icon: 'shield'
  )

  puts "Created #{user.goals.count} goals"
end

# Create exchange rates
puts 'Creating exchange rates...'
ExchangeRate.find_or_create_by!(from_currency: 'USD', to_currency: 'KZT', date: Date.current) do |r|
  r.rate = 450.0
end
ExchangeRate.find_or_create_by!(from_currency: 'KZT', to_currency: 'USD', date: Date.current) do |r|
  r.rate = 1.0 / 450.0
end

puts 'Seeding complete!'
