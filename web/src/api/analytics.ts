import api from './client';
import type { DashboardData } from '@/types';

export type SummaryData = {
  income: number;
  expense: number;
  cashback: number;
  net_expense: number;
  balance: number;
  transaction_count: number;
  period: {
    start_date: string;
    end_date: string;
  };
};

export const analyticsApi = {
  getDashboard: async (): Promise<DashboardData> => {
    const response = await api.get('/analytics/dashboard');
    return response.data;
  },

  getByCategory: async (params?: {
    start_date?: string;
    end_date?: string;
    type?: 'expense' | 'income';
    account_id?: number;
  }) => {
    const response = await api.get('/analytics/by_category', { params });
    return response.data;
  },

  getByPeriod: async (params?: {
    period?: 'daily' | 'weekly' | 'monthly' | 'yearly';
    months?: number;
    type?: 'expense' | 'income';
    account_id?: number;
  }) => {
    const response = await api.get('/analytics/by_period', { params });
    return response.data;
  },

  getSummary: async (params?: {
    start_date?: string;
    end_date?: string;
  }): Promise<SummaryData> => {
    const response = await api.get('/analytics/summary', { params });
    return response.data;
  },
};
