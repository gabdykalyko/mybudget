import apiClient from './client';
import type { Account } from '@/types';

export const accountsApi = {
  getAll: async (): Promise<Account[]> => {
    const response = await apiClient.get('/accounts');
    return response.data;
  },

  get: async (id: number): Promise<Account> => {
    const response = await apiClient.get(`/accounts/${id}`);
    return response.data;
  },

  create: async (data: {
    name: string;
    account_type: string;
    balance: number;
    color: string;
    icon?: string;
  }): Promise<Account> => {
    const response = await apiClient.post('/accounts', {
      account: { ...data, currency: 'KZT' },
    });
    return response.data;
  },

  update: async (
    id: number,
    data: Partial<{
      name: string;
      account_type: string;
      balance: number;
      color: string;
      icon?: string;
    }>
  ): Promise<Account> => {
    const response = await apiClient.patch(`/accounts/${id}`, {
      account: data,
    });
    return response.data;
  },

  remove: async (id: number): Promise<void> => {
    await apiClient.delete(`/accounts/${id}`);
  },
};

