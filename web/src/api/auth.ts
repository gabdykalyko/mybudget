import api from './client';
import type { User } from '@/types';

export interface SignUpParams {
  email: string;
  password: string;
  password_confirmation: string;
  name: string;
  default_currency: 'KZT' | 'USD';
}

export interface SignInParams {
  email: string;
  password: string;
}

export interface AuthResponse {
  message: string;
  user: User;
  token?: string;
}

export const authApi = {
  signUp: async (params: SignUpParams): Promise<AuthResponse> => {
    const response = await api.post('/auth/sign_up', { user: params });
    return response.data;
  },

  signIn: async (params: SignInParams): Promise<AuthResponse> => {
    const response = await api.post('/auth/sign_in', { user: params });
    return response.data;
  },

  signOut: async (): Promise<void> => {
    await api.delete('/auth/sign_out');
  },

  getCurrentUser: async (): Promise<User> => {
    const response = await api.get('/user');
    return response.data;
  },
};







