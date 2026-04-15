import api from './client';
import type { Category } from '@/types';

export const categoriesApi = {
  getAll: async (type?: 'expense' | 'income'): Promise<Category[]> => {
    const response = await api.get('/categories', { params: { type } });
    return response.data;
  },

  create: async (params: {
    name: string;
    category_type: 'expense' | 'income';
    color: string;
    icon: string;
    parent_id?: number | null;
  }): Promise<Category> => {
    const response = await api.post('/categories', { category: params });
    return response.data;
  },

  update: async (
    id: number,
    params: {
      name?: string;
      color?: string;
      icon?: string;
      parent_id?: number | null;
    }
  ): Promise<Category> => {
    const response = await api.patch(`/categories/${id}`, { category: params });
    return response.data;
  },

  delete: async (id: number): Promise<void> => {
    await api.delete(`/categories/${id}`);
  },
};







