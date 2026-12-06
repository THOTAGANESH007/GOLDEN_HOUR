import { render } from '@testing-library/react';
import axe from 'axe-core';
import { beforeEach, describe, it, expect } from 'vitest';
import App from './App';
import ReportGenerator from './pages/Reports/ReportGenerator';
import TenantList from './pages/Tenants/TenantList';
import { TenantItem } from './pages/Tenants/types';
import { useAuthStore } from './store/authStore';

const SAMPLE_TENANTS: TenantItem[] = [
  {
    id: '11111111-1111-1111-1111-111111111111',
    name: 'Apollo Hospitals',
    domain: 'apollo.goldenhour.com',
    status: 'active',
    user_count: 142,
    created_at: '2026-12-01T10:00:00Z',
  },
];

describe('Admin Web Accessibility Audit (axe-core)', () => {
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
  it('App dashboard passes axe-core WCAG rules with zero critical/serious violations', async () => {
    const { container } = render(<App initialTenants={SAMPLE_TENANTS} />);
    const results = await axe.run(container, {
      rules: {
        'color-contrast': { enabled: false }, // jsdom lacks computed CSS layout painting
        region: { enabled: false },
      },
    });
    expect(results.violations).toEqual([]);
  });

  it('ReportGenerator passes axe-core checks with proper form labels', async () => {
    const { container } = render(<ReportGenerator />);
    const results = await axe.run(container, {
      rules: {
        'color-contrast': { enabled: false },
        region: { enabled: false },
      },
    });
    expect(results.violations).toEqual([]);
  });

  it('TenantList passes axe-core checks for interactive controls and table structure', async () => {
    const { container } = render(
      <TenantList tenants={SAMPLE_TENANTS} onSelectTenant={() => {}} />
    );
    const results = await axe.run(container, {
      rules: {
        'color-contrast': { enabled: false },
        region: { enabled: false },
      },
    });
    expect(results.violations).toEqual([]);
  });
});

