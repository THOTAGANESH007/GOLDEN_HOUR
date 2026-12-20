import { create } from 'zustand';
import { TenantItem } from '../pages/Tenants/types';
import { API_BASE_URL } from '../services/apiClient';

export interface HealthStatus {
  status: string;
  environment: string;
  version: string;
}

export type AdminRole =
  | 'SUPER_ADMIN'
  | 'MANAGER'
  | 'VIEWER'
  | 'TENANT_ADMIN'
  | 'MODERATOR';

interface AdminStoreState {
  health: HealthStatus | null;
  healthLoading: boolean;
  activeTenantContextId: string;
  userRole: AdminRole;
  tenants: TenantItem[] | undefined;
  mobileSidebarOpen: boolean;
  setActiveTenantContextId: (tenantId: string) => void;
  setUserRole: (role: AdminRole) => void;
  setTenants: (
    updater:
      TenantItem[] | undefined | ((prev: TenantItem[] | undefined) => TenantItem[] | undefined),
  ) => void;
  setMobileSidebarOpen: (open: boolean) => void;
  fetchHealth: () => Promise<void>;
}

export const useAdminStore = create<AdminStoreState>((set) => ({
  health: null,
  healthLoading: true,
  activeTenantContextId: 'all',
  userRole: 'SUPER_ADMIN',
  tenants: undefined,
  mobileSidebarOpen: false,

  setActiveTenantContextId: (tenantId) => set({ activeTenantContextId: tenantId }),

  setUserRole: (role) => set({ userRole: role }),

  setTenants: (updater) =>
    set((state) => ({
      tenants: typeof updater === 'function' ? updater(state.tenants) : updater,
    })),

  setMobileSidebarOpen: (open) => set({ mobileSidebarOpen: open }),

  fetchHealth: async () => {
    set({ healthLoading: true });
    try {
      const res = await fetch(`${API_BASE_URL.replace(/\/api\/v1\/?$/, '')}/health`);
      if (res.ok) {
        const data = (await res.json()) as HealthStatus;
        set({ health: data, healthLoading: false });
      } else {
        set({
          health: { status: 'degraded', environment: 'local', version: '1.0.4' },
          healthLoading: false,
        });
      }
    } catch {
      set({
        health: { status: 'unreachable', environment: 'offline', version: '1.0.4' },
        healthLoading: false,
      });
    }
  },
}));
