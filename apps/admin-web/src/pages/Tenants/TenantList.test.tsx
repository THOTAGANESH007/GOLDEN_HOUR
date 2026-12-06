import { render, screen, fireEvent } from '@testing-library/react';
import '@testing-library/jest-dom';
import { beforeEach, describe, it, expect, vi } from 'vitest';
import TenantList from './TenantList';
import { TenantItem } from './types';
import App from '../../App';
import { useAuthStore } from '../../store/authStore';

const MOCK_TENANTS: TenantItem[] = [
  {
    id: '11111111-1111-1111-1111-111111111111',
    name: 'Apollo Hospitals',
    domain: 'apollo.goldenhour.com',
    status: 'active',
    user_count: 142,
    admins: [
      {
        id: 'a1',
        email: 'admin@apollo.org',
        role: 'admin',
      },
    ],
    created_at: '2026-12-01T10:00:00Z',
  },
  {
    id: '22222222-2222-2222-2222-222222222222',
    name: 'Fortis Emergency Care',
    domain: 'fortis.goldenhour.com',
    status: 'suspended',
    user_count: 28,
    admins: [],
    created_at: '2026-12-02T09:00:00Z',
  },
];

describe('Admin Tenants Components (Phase 6)', () => {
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
  });
  it('TenantList renders mock tenants with status pills, domains, and user counts', () => {
    const onSelect = vi.fn();
    const onCreate = vi.fn();

    render(
      <TenantList
        tenants={MOCK_TENANTS}
        onSelectTenant={onSelect}
        onCreateTenant={onCreate}
      />
    );

    expect(screen.getByText('Apollo Hospitals')).toBeInTheDocument();
    expect(screen.getByText('apollo.goldenhour.com')).toBeInTheDocument();
    expect(screen.getByText('142 users')).toBeInTheDocument();
    expect(screen.getByText('active')).toBeInTheDocument();

    expect(screen.getByText('Fortis Emergency Care')).toBeInTheDocument();
    expect(screen.getByText('suspended')).toBeInTheDocument();
    expect(screen.getByText('28 users')).toBeInTheDocument();

    const searchInput = screen.getByLabelText('Search tenants');
    fireEvent.change(searchInput, { target: { value: 'Apollo' } });

    expect(screen.getByText('Apollo Hospitals')).toBeInTheDocument();
    expect(screen.queryByText('Fortis Emergency Care')).not.toBeInTheDocument();

    fireEvent.click(screen.getByText('Manage'));
    expect(onSelect).toHaveBeenCalledWith(MOCK_TENANTS[0]);

    fireEvent.click(screen.getByText('+ New Tenant'));
    expect(onCreate).toHaveBeenCalledTimes(1);
  });

  it('App hides Tenants sidebar entry for non-SUPER_ADMIN and shows it with header switcher for SUPER_ADMIN', async () => {
    const { unmount } = render(
      <App initialRole="TENANT_ADMIN" initialTenants={MOCK_TENANTS} />
    );

    expect(screen.queryByRole('button', { name: 'Tenants' })).not.toBeInTheDocument();
    expect(screen.getByLabelText('Tenant context switcher')).toBeInTheDocument();

    unmount();

    render(<App initialRole="SUPER_ADMIN" initialTenants={MOCK_TENANTS} />);

    const tenantsNav = screen.getByRole('button', { name: 'Tenants' });
    expect(tenantsNav).toBeInTheDocument();
    fireEvent.click(tenantsNav);

    expect(
      await screen.findByText('Enterprise Tenants', {}, { timeout: 4000 }),
    ).toBeInTheDocument();
    expect(screen.getByText('Apollo Hospitals')).toBeInTheDocument();

    // Verify detail navigation
    fireEvent.click(screen.getAllByText('Manage')[0]);
    expect(
      await screen.findByText('Assigned Tenant Admins', {}, { timeout: 4000 }),
    ).toBeInTheDocument();
    expect(screen.getByText('admin@apollo.org')).toBeInTheDocument();
  });
});

