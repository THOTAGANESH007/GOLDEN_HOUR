import { expect, test } from '@playwright/test';

import { loginAsSuperAdmin, mockApi } from './support';

test('user management: edit a user role and see the updated row', async ({ page }) => {
  await loginAsSuperAdmin(page);

  const userRow = {
    id: 'user-e2e-1',
    email: 'anita@goldenhr.in',
    phone: '+919800001111',
    full_name: 'Anita Verma',
    role: 'USER',
    is_active: true,
    created_at: '2026-12-01T10:00:00Z',
  };
  await mockApi(page, 'GET', '/api/v1/admin/users/stats', {
    total_users: 1,
    active_users: 1,
    new_this_week: 1,
  });
  await mockApi(page, 'GET', '/api/v1/admin/users', {
    items: [userRow],
    total: 1,
    page: 1,
    page_size: 50,
  });
  await mockApi(page, 'PATCH', '/api/v1/admin/users/user-e2e-1', { ...userRow, role: 'MANAGER' });

  await page.getByRole('button', { name: 'Users', exact: true }).click();
  await expect(page.getByText('Anita Verma')).toBeVisible();

  await page.getByRole('button', { name: 'Edit' }).first().click();
  await page.locator('#user-edit-role').selectOption('MANAGER');
  await page.getByRole('button', { name: 'Save Changes' }).click();

  // The row itself shows the new role (the role filter also lists MANAGER).
  await expect(page.getByRole('row', { name: /Anita Verma/ })).toContainText('MANAGER');
});
