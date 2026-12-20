import { expect, test } from '@playwright/test';

import { loginAsSuperAdmin, mockApi } from './support';

test('notifications: compose and send a push, then see it in history', async ({ page }) => {
  await loginAsSuperAdmin(page);

  await mockApi(page, 'GET', '/api/v1/admin/users', {
    items: [
      {
        id: 'u-notif-1',
        email: 'priya@goldenhr.in',
        phone: '+919800003333',
        full_name: 'Priya Nair',
        role: 'USER',
        is_active: true,
        created_at: '2026-12-02T10:00:00Z',
      },
    ],
    total: 1,
    page: 1,
    page_size: 20,
  });
  await mockApi(page, 'GET', '/api/v1/admin/notifications/history', {
    items: [],
    total: 0,
    page: 1,
    page_size: 20,
  });
  await mockApi(page, 'POST', '/api/v1/admin/notifications/push', () => ({
    status: 201,
    body: {
      id: 'notif-e2e-1',
      title: 'Safety Drill Advisory',
      body: 'Verify your blood group & ICE contacts.',
      category: 'safety_tip',
      recipient_user_ids: ['u-notif-1'],
      broadcast_all: false,
      target_count: 1,
      sent_count: 1,
      failed_count: 0,
      delivery_status: 'sent',
      created_at: '2026-12-07T12:00:00Z',
    },
  }));

  await page.getByRole('button', { name: 'Notifications', exact: true }).click();
  await page.locator('#notif-title-input').fill('Safety Drill Advisory');
  await page.locator('#notif-body-input').fill('Verify your blood group & ICE contacts.');
  await page.locator('label', { hasText: 'Priya Nair' }).click();
  await page.getByRole('button', { name: 'Send Notification' }).click();

  await expect(page.getByText('Safety Drill Advisory').first()).toBeVisible();
  await expect(page.getByText('1 / 0')).toBeVisible();
});
