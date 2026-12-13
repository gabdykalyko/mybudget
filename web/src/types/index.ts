export interface User {
  id: number;
  email: string | null; // null for accounts created through Telegram
  name: string;
  default_currency: 'KZT';
  created_at: string;
  telegram_linked: boolean;
  telegram_username: string | null;
}

export interface Category {
  id: number;
  name: string;
  category_type: 'expense' | 'income';
  color: string;
  icon: string;
  is_default?: boolean;
  parent_id?: number | null;
  subcategories?: Category[];
}

export interface Account {
  id: number;
  name: string;
  account_type: 'cash' | 'card' | 'savings' | 'investment';
  balance: number;
  currency: 'KZT';
  color: string;
  icon?: string;
}

export interface Transaction {
  id: number;
  transaction_type: 'expense' | 'income';
  amount: number;
  currency: 'KZT';
  converted_amount: number;
  description: string;
  transaction_date: string;
  created_at: string;
  category: Category | null;
  account: Account | null;
  cashback_amount: number | null;
}

export interface Budget {
  id: number;
  category_id: number;
  category: Category;
  amount: number;
  spent: number;
  period: 'monthly' | 'weekly' | 'yearly';
  start_date: string;
  end_date: string;
}

export interface Goal {
  id: number;
  name: string;
  target_amount: number;
  current_amount: number;
  deadline: string;
  color: string;
  icon: string;
}

export interface Transfer {
  id: number;
  from_account: {
    id: number;
    name: string;
    account_type: string;
    color: string;
  };
  to_account: {
    id: number;
    name: string;
    account_type: string;
    color: string;
  };
  amount: number;
  currency: 'KZT';
  description: string | null;
  transfer_date: string;
  created_at: string;
}

export interface DashboardData {
  balance: {
    total_income: number;
    total_expense: number;
    balance: number;
    currency: string;
  };
  this_month: {
    income: number;
    expense: number;
    transaction_count: number;
  };
  recent_transactions: Transaction[];
}

