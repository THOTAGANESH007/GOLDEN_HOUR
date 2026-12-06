import { create } from 'zustand';

export type AdminAuthRole =
  | 'SUPER_ADMIN'
  | 'MANAGER'
  | 'VIEWER'
  | 'TENANT_ADMIN'
  | 'MODERATOR';

export interface AdminAuthUser {
  id: string;
  email: string | null;
  role: AdminAuthRole | string;
  tenant_id?: string | null;
  permissions: string[];
}

interface StoredAuthSnapshot {
  accessToken: string | null;
  refreshToken: string | null;
  user: AdminAuthUser | null;
}

const STORAGE_KEY = 'gh_admin_auth';

function readStoredAuth(): StoredAuthSnapshot {
  try {
    if (typeof window === 'undefined' || !window.localStorage) {
      return { accessToken: null, refreshToken: null, user: null };
    }
    const raw = window.localStorage.getItem(STORAGE_KEY);
    if (!raw) {
      return { accessToken: null, refreshToken: null, user: null };
    }
    const parsed = JSON.parse(raw) as Partial<StoredAuthSnapshot>;
    return {
      accessToken: typeof parsed.accessToken === 'string' ? parsed.accessToken : null,
      refreshToken: typeof parsed.refreshToken === 'string' ? parsed.refreshToken : null,
      user: parsed.user ?? null,
    };
  } catch {
    return { accessToken: null, refreshToken: null, user: null };
  }
}

function writeStoredAuth(snapshot: StoredAuthSnapshot): void {
  try {
    if (typeof window === 'undefined' || !window.localStorage) return;
    if (!snapshot.accessToken || !snapshot.user) {
      window.localStorage.removeItem(STORAGE_KEY);
    } else {
      window.localStorage.setItem(STORAGE_KEY, JSON.stringify(snapshot));
    }
  } catch {
    // Ignore storage quota or private mode failures cleanly
  }
}

interface AuthStoreState {
  accessToken: string | null;
  refreshToken: string | null;
  user: AdminAuthUser | null;
  isAuthenticated: boolean;
  setSession: (payload: {
    accessToken: string;
    refreshToken: string;
    user: AdminAuthUser;
  }) => void;
  updateTokens: (accessToken: string, refreshToken?: string | null) => void;
  setUserRoleOverride: (role: AdminAuthRole | string) => void;
  clearSession: () => void;
}

const initial = readStoredAuth();

export const useAuthStore = create<AuthStoreState>((set, get) => ({
  accessToken: initial.accessToken,
  refreshToken: initial.refreshToken,
  user: initial.user,
  isAuthenticated: Boolean(initial.accessToken && initial.user),

  setSession: ({ accessToken, refreshToken, user }) => {
    writeStoredAuth({ accessToken, refreshToken, user });
    set({
      accessToken,
      refreshToken,
      user,
      isAuthenticated: true,
    });
  },

  updateTokens: (accessToken, refreshToken) => {
    const nextRefresh = refreshToken !== undefined ? refreshToken : get().refreshToken;
    const user = get().user;
    writeStoredAuth({ accessToken, refreshToken: nextRefresh, user });
    set({
      accessToken,
      refreshToken: nextRefresh,
      isAuthenticated: Boolean(accessToken && user),
    });
  },

  setUserRoleOverride: (role) => {
    const currentUser = get().user;
    if (!currentUser) return;
    const updatedUser: AdminAuthUser = { ...currentUser, role };
    writeStoredAuth({
      accessToken: get().accessToken,
      refreshToken: get().refreshToken,
      user: updatedUser,
    });
    set({ user: updatedUser });
  },

  clearSession: () => {
    writeStoredAuth({ accessToken: null, refreshToken: null, user: null });
    set({
      accessToken: null,
      refreshToken: null,
      user: null,
      isAuthenticated: false,
    });
  },
}));
