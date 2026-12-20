import { expect, test } from '@playwright/test';

import { mockApi, stubDashboardTelemetry } from './support';

test('admin login: rejects a wrong password, then opens the dashboard', async ({ page }) => {
  await stubDashboardTelemetry(page);
  await mockApi(page, 'POST', '/api/v1/admin/auth/login', (body) =>
    (body as { password?: string }).password === 'wrong-password'
      ? { status: 401, body: { detail: 'Invalid email or password' } }
      : {
          body: {
            access_token: 'e2e-access-token',
            refresh_token: 'e2e-refresh-token',
            token_type: 'bearer',
            user: {
              id: 'admin-1',
              email: 'super@goldenhr.in',
              role: 'SUPER_ADMIN',
              permissions: ['users:read', 'audit:read'],
            },
          },
        },
  );

  // Signed-out visitors are sent to the login page.
  await page.goto('/');
  await expect(page).toHaveURL(/\/login/);

  await page.locator('#admin-login-email').fill('super@goldenhr.in');
  await page.locator('#admin-login-password').fill('wrong-password');
  await page.getByRole('button', { name: 'Sign In' }).click();
  await expect(page.getByText('Invalid email or password')).toBeVisible();

  await page.locator('#admin-login-password').fill('ValidAdmin!2026');
  await page.getByRole('button', { name: 'Sign In' }).click();

  await expect(page.getByText('Golden Hour — Admin Portal')).toBeVisible();
  await expect(page.getByTestId('metric-total-users')).toContainText('48');
});
