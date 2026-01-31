import api from './client';

export type BudgetWithProgress = {
  id: number;
  amount: number;
  currency: 'KZT';
  period: 'monthly' | 'weekly' | 'yearly';
  start_date: string;
  category: {
    id: number;
    name: string;
    color: string;
    icon: string;
  };
  spent_amount: number;
  remaining_amount: number;
  progress_percentage: number;
  exceeded: boolean;
};

export const budgetsApi = {
  getAll: async (): Promise<BudgetWithProgress[]> => {
    const response = await api.get('/budgets');
    return response.data;
  },

  get: async (id: number): Promise<BudgetWithProgress> => {
    const response = await api.get(`/budgets/${id}`);
    return response.data;
  },

  create: async (params: {
    category_id: number;
    amount: number;
    currency: 'KZT';
    period: 'monthly' | 'weekly' | 'yearly';
    start_date: string;
  }): Promise<BudgetWithProgress> => {
    const response = await api.post('/budgets', { budget: params });
    return response.data;
  },

  update: async (id: number, params: Partial<{
    amount: number;
    period: 'monthly' | 'weekly' | 'yearly';
    start_date: string;
  }>): Promise<BudgetWithProgress> => {
    const response = await api.patch(`/budgets/${id}`, { budget: params });
    return response.data;
  },

  delete: async (id: number): Promise<void> => {
    await api.delete(`/budgets/${id}`);
  },
};
