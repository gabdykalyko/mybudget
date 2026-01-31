import api from './client';
import type { Transfer } from '@/types';

export interface TransferParams {
  from_account_id: number;
  to_account_id: number;
  amount: number;
  currency: 'KZT';
  description?: string;
  transfer_date: string;
}

export const transfersApi = {
  getAll: async (params?: {
    page?: number;
    per_page?: number;
    start_date?: string;
    end_date?: string;
  }): Promise<Transfer[]> => {
    const response = await api.get('/transfers', { params });
    return response.data;
  },

  getOne: async (id: number): Promise<Transfer> => {
    const response = await api.get(`/transfers/${id}`);
    return response.data;
  },

  create: async (params: TransferParams): Promise<Transfer> => {
    const response = await api.post('/transfers', { transfer: params });
    return response.data;
  },

  update: async (id: number, params: Partial<TransferParams>): Promise<Transfer> => {
    const response = await api.patch(`/transfers/${id}`, { transfer: params });
    return response.data;
  },

  delete: async (id: number): Promise<void> => {
    await api.delete(`/transfers/${id}`);
  },
};
