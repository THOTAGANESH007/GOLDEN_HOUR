import '@testing-library/jest-dom/vitest';
import { fireEvent, render, screen } from '@testing-library/react';
import { describe, expect, it, beforeEach } from 'vitest';
import App from './App';
import { useAdminStore } from './store/adminStore';
import { useAuthStore } from './store/authStore';
import { goldenHourAdminTheme } from './theme/muiTheme';

describe('Admin Panel Phase 1 — Setup, Theme, Store & Layout Routing', () => {
  beforeEach(() => {
    useAuthStore.getState().setSession({
      accessToken: 'test-access-token',
      refreshToken: 'test-refresh-token',
      user: {
        id: 'admin-1',
        email: 'admin@goldenhr.in',
        role: 'SUPER_ADMIN',
        permissions: [],
      },
    });
    useAdminStore.setState({
      activeTenantContextId: 'all',
      userRole: 'SUPER_ADMIN',
      tenants: undefined,
      mobileSidebarOpen: false,
    });
  });

  it('configures Golden Hour dark MUI theme branding', () => {
    expect(goldenHourAdminTheme.palette.mode).toBe('dark');
    expect(goldenHourAdminTheme.palette.primary.main).toBe('#DC2626');
    expect(goldenHourAdminTheme.palette.background.default).toBe('#0B1120');
  });

  it('updates Zustand adminStore state cleanly', () => {
    useAdminStore.getState().setActiveTenantContextId('tenant-42');
    useAdminStore.getState().setUserRole('TENANT_ADMIN');
    useAdminStore.getState().setMobileSidebarOpen(true);

    const state = useAdminStore.getState();
    expect(state.activeTenantContextId).toBe('tenant-42');
    expect(state.userRole).toBe('TENANT_ADMIN');
    expect(state.mobileSidebarOpen).toBe(true);
  });

  it('renders MUI AdminLayout and navigates routes via sidebar', async () => {
    render(<App />);

    expect(screen.getByText('Universal Emergency QRs')).toBeInTheDocument();
    expect(screen.getByText('India DPDPA 2023 Compliant')).toBeInTheDocument();

    fireEvent.click(screen.getByRole('button', { name: 'Forum' }));
    expect(await screen.findByLabelText('Search threads')).toBeInTheDocument();

    fireEvent.click(screen.getByRole('button', { name: 'Dashboard' }));
    expect(await screen.findByText('Emergency Response & ICE Audit Logs')).toBeInTheDocument();
  });
});
