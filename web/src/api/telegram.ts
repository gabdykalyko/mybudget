import api from './client';
import type { User } from '@/types';

export type TelegramPurpose = 'login' | 'link';

export interface TelegramPollResult {
  status: 'pending' | 'confirmed' | 'linked' | 'rejected' | 'expired';
  token?: string;
  user?: User;
}

export const telegramApi = {
  status: async (): Promise<{ enabled: boolean; bot: string | null }> => {
    const response = await api.get('/auth/telegram/status');
    return response.data;
  },

  start: async (purpose: TelegramPurpose, token: string, secret: string): Promise<void> => {
    await api.post(purpose === 'link' ? '/user/telegram' : '/auth/telegram', { token, secret });
  },

  // 410 Gone carries the final status (rejected / expired) in its body.
  poll: async (token: string, secret: string): Promise<TelegramPollResult> => {
    const response = await api.get(`/auth/telegram/${token}`, {
      headers: { 'X-Login-Secret': secret },
      validateStatus: (s) => s === 200 || s === 410 || s === 429,
    });
    return response.status === 429 ? { status: 'pending' } : response.data;
  },

  unlink: async (): Promise<User> => {
    const response = await api.delete('/user/telegram');
    return response.data;
  },
};
