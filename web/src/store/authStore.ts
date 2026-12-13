import { create } from 'zustand';
import type { User } from '@/types';
import { authApi, type SignInParams, type SignUpParams } from '@/api/auth';

interface AuthState {
  user: User | null;
  isLoading: boolean;
  isAuthenticated: boolean;
  error: string | null;

  signIn: (params: SignInParams) => Promise<void>;
  signUp: (params: SignUpParams) => Promise<void>;
  signOut: () => Promise<void>;
  loadUser: () => Promise<void>;
  clearError: () => void;
  setSession: (token: string, user: User) => void;
  setUser: (user: User) => void;
}

export const useAuthStore = create<AuthState>((set) => ({
  user: null,
  isLoading: true,
  isAuthenticated: false,
  error: null,

  signIn: async (params) => {
    set({ isLoading: true, error: null });
    try {
      const response = await authApi.signIn(params);
      if (response.token) {
        localStorage.setItem('token', response.token);
      }
      set({ user: response.user, isAuthenticated: true, isLoading: false });
    } catch (error: unknown) {
      const message = (error as { response?: { data?: { error?: string } } })?.response?.data?.error || 'Failed to sign in';
      set({ error: message, isLoading: false });
      throw error;
    }
  },

  signUp: async (params) => {
    set({ isLoading: true, error: null });
    try {
      const response = await authApi.signUp(params);
      if (response.token) {
        localStorage.setItem('token', response.token);
      }
      set({ user: response.user, isAuthenticated: true, isLoading: false });
    } catch (error: unknown) {
      const err = error as { response?: { data?: { errors?: string[] } } };
      const message = err?.response?.data?.errors?.join(', ') || 'Failed to sign up';
      set({ error: message, isLoading: false });
      throw error;
    }
  },

  signOut: async () => {
    set({ isLoading: true });
    try {
      await authApi.signOut();
    } catch {
      // Ignore errors
    } finally {
      localStorage.removeItem('token');
      set({ user: null, isAuthenticated: false, isLoading: false });
    }
  },

  loadUser: async () => {
    const token = localStorage.getItem('token');
    if (!token) {
      set({ isLoading: false, isAuthenticated: false });
      return;
    }

    try {
      const user = await authApi.getCurrentUser();
      set({ user, isAuthenticated: true, isLoading: false });
    } catch {
      localStorage.removeItem('token');
      set({ isLoading: false, isAuthenticated: false });
    }
  },

  clearError: () => set({ error: null }),

  // After "Войти через Telegram": the server hands out the same JWT as a password sign in.
  setSession: (token, user) => {
    localStorage.setItem('token', token);
    set({ user, isAuthenticated: true, isLoading: false, error: null });
  },

  setUser: (user) => set({ user }),
}));







