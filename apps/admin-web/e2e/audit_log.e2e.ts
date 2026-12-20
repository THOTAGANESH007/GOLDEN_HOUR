import { expect, test } from '@playwright/test';

import { loginAsSuperAdmin, mockApi } from './support';

test('audit log: revoking a QR code shows up in the audit log', async ({ page }) => {
  await loginAsSuperAdmin(page);

  const auditEntries: Array<Record<string, unknown>> = [];

  await mockApi(page, 'GET', '/api/v1/admin/qr', {
    items: [
      {
        id: 'qr-e2e-1',
        user_id: 'u-1',
        qr_uid: 'GHE2EQR1',
        qr_is_active: true,
        owner_name: 'Karthik Iyer',
        owner_email: 'karthik@goldenhr.in',
        scan_count: 2,
        last_scanned_at: '2026-12-06T08:00:00Z',
      },
    ],
    total: 1,
    page: 1,
    page_size: 50,
  });
  await mockApi(page, 'POST', '/api/v1/admin/qr/qr-e2e-1/revoke', () => {
    auditEntries.splice(0, auditEntries.length, {
      id: 'audit-e2e-1',
      admin_id: 'admin-e2e-1',
      admin_email: 'super@goldenhr.in',
      action: 'qr.revoke',
      resource_type: 'qr_code',
      resource_id: 'qr-e2e-1',
      details: { qr_uid: 'GHE2EQR1' },
      ip_address: '127.0.0.1',
      created_at: '2026-12-07T14:00:00Z',
    });
    return {
      body: {
        id: 'qr-e2e-1',
        qr_uid: 'GHE2EQR1',
        qr_is_active: false,
        message: 'QR code revoked cleanly',
      },
    };
  });
  // Built per request, so it reflects the revoke above.
  await mockApi(page, 'GET', '/api/v1/admin/audit', () => ({
    body: { items: auditEntries, total: auditEntries.length, page: 1, page_size: 50 },
  }));

  await page.getByRole('button', { name: 'QR Codes', exact: true }).click();
  const revoke = page.waitForResponse((r) => r.url().endsWith('/qr/qr-e2e-1/revoke'));
  await page.getByRole('button', { name: 'Revoke' }).click();
  await revoke;

  await page.getByRole('button', { name: 'Audit Log', exact: true }).click();
  // Check the table, not the action filter (which also lists qr.revoke).
  const auditTable = page.getByRole('table', { name: 'Audit log table' });
  await expect(auditTable.getByText('qr.revoke')).toBeVisible();
  await expect(auditTable.getByText('GHE2EQR1')).toBeVisible();
});
