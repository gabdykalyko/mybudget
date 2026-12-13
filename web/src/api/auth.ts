import api from './client';
import type { User } from '@/types';

// Signing in is Telegram-only (see api/telegram.ts).
export const authApi = {
  signOut: async (): Promise<void> => {
    await api.delete('/auth/sign_out');
  },

  updateUser: async (params: { name: string }): Promise<User> => {
    const response = await api.patch('/user', { user: params });
    return response.data;
  },

  getCurrentUser: async (): Promise<User> => {
    const response = await api.get('/user');
    return response.data;
  },
};
