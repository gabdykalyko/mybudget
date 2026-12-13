import { create } from 'zustand';
import type { User } from '@/types';
import { authApi } from '@/api/auth';

interface AuthState {
  user: User | null;
  isLoading: boolean;
  isAuthenticated: boolean;
  error: string | null;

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

  // After "Войти через Telegram": the server hands out the session JWT.
  setSession: (token, user) => {
    localStorage.setItem('token', token);
    set({ user, isAuthenticated: true, isLoading: false, error: null });
  },

  setUser: (user) => set({ user }),
}));







