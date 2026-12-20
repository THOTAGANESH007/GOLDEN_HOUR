// Shared helpers for the admin panel end-to-end tests.
import { expect, type Page } from '@playwright/test';

type Reply = { status?: number; body: unknown };

// The built app calls the API on another origin (VITE_API_URL), so mocked
// responses need CORS headers and preflight requests need answering.
const CORS_HEADERS = {
  'access-control-allow-origin': '*',
  'access-control-allow-headers': '*',
  'access-control-allow-methods': 'GET, POST, PATCH, PUT, DELETE, OPTIONS',
};

/**
 * Mock one backend endpoint. `path` is matched against the end of the URL
 * path (query strings are ignored), e.g. '/api/v1/admin/users'.
 * `reply` is a JSON body, or a function of the request body returning
 * `{ status, body }`.
 */
export async function mockApi(
  page: Page,
  method: string,
  path: string,
  reply: unknown | ((requestBody: unknown) => Reply),
): Promise<void> {
  await page.route(
    (url) => url.pathname.endsWith(path),
    async (route) => {
      const request = route.request();
      if (request.method() === 'OPTIONS') {
        await route.fulfill({ status: 204, headers: CORS_HEADERS });
        return;
      }
      if (request.method() !== method) {
        await route.fallback();
        return;
      }
      const { status = 200, body } =
        typeof reply === 'function'
          ? (reply as (b: unknown) => Reply)(request.postDataJSON())
          : { body: reply };
      await route.fulfill({
        status,
        headers: CORS_HEADERS,
        contentType: 'application/json',
        body: JSON.stringify(body),
      });
    },
  );
}

export async function stubDashboardTelemetry(page: Page): Promise<void> {
  await mockApi(page, 'GET', '/health', {
    status: 'healthy',
    environment: 'e2e',
    version: '1.0.0',
  });
  await mockApi(page, 'GET', '/api/v1/admin/analytics/overview', {
    total_users: 48,
    active_users: 44,
    new_registrations_7d: 5,
    sos_today: 2,
    active_qrs: 41,
    total_scans_30d: 96,
    top_scanned_qrs: [{ qr_uid: 'GH998877', scan_count: 11 }],
  });
  await mockApi(page, 'GET', '/api/v1/admin/analytics/sos-stats', {
    days: 30,
    total_sos: 2,
    series: [{ date: '2026-12-07', count: 2 }],
  });
  await mockApi(page, 'GET', '/api/v1/admin/analytics/user-stats', {
    days: 30,
    total_users: 48,
    active_users: 44,
    new_in_period: 5,
    series: [{ date: '2026-12-07', count: 5 }],
  });
  await mockApi(page, 'GET', '/api/v1/admin/analytics/scan-heatmap', {
    days: 30,
    total_points: 0,
    points: [],
  });
}

export const superAdminSession = {
  access_token: 'e2e-access-token',
  refresh_token: 'e2e-refresh-token',
  token_type: 'bearer',
  user: {
    id: 'admin-e2e-1',
    email: 'super@goldenhr.in',
    role: 'SUPER_ADMIN',
    permissions: ['users:read', 'users:write', 'notifications:send', 'audit:read', 'qr:manage'],
  },
};

/** Sign in through the real login form with a mocked backend. */
export async function loginAsSuperAdmin(page: Page): Promise<void> {
  await stubDashboardTelemetry(page);
  await mockApi(page, 'POST', '/api/v1/admin/auth/login', superAdminSession);

  await page.goto('/login');
  await page.locator('#admin-login-email').fill('super@goldenhr.in');
  await page.locator('#admin-login-password').fill('StrongPass!2026');
  await page.getByRole('button', { name: 'Sign In' }).click();
  await expect(page.getByText('Total Users')).toBeVisible();
}
