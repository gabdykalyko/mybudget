import api from './client';
import type { Transaction } from '@/types';

export interface TransactionParams {
  account_id?: number;
  category_id: number;
  transaction_type: 'expense' | 'income';
  amount: number;
  currency: 'KZT';
  description?: string;
  transaction_date: string;
  cashback_amount?: number;
}

export const transactionsApi = {
  getAll: async (params?: {
    page?: number;
    per_page?: number;
    start_date?: string;
    end_date?: string;
    category_id?: number;
    account_id?: number;
    type?: 'expense' | 'income';
  }): Promise<Transaction[]> => {
    const response = await api.get('/transactions', { params });
    return response.data;
  },

  getOne: async (id: number): Promise<Transaction> => {
    const response = await api.get(`/transactions/${id}`);
    return response.data;
  },

  create: async (params: TransactionParams): Promise<Transaction> => {
    const response = await api.post('/transactions', { transaction: params });
    return response.data;
  },

  update: async (id: number, params: Partial<TransactionParams>): Promise<Transaction> => {
    const response = await api.patch(`/transactions/${id}`, { transaction: params });
    return response.data;
  },

  delete: async (id: number): Promise<void> => {
    await api.delete(`/transactions/${id}`);
  },
};

