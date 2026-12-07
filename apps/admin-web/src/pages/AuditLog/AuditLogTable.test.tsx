import '@testing-library/jest-dom/vitest';
import { fireEvent, render, screen, waitFor } from '@testing-library/react';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import App from '../../App';
import { AdminAuditItem } from '../../services/auditService';
import { useAuthStore } from '../../store/authStore';
import AuditLogTable from './AuditLogTable';

const MOCK_LOGS: AdminAuditItem[] = [
  {
    id: 'audit-1',
    admin_id: 'admin-1',
    admin_email: 'super@goldenhr.in',
    action: 'qr.revoke',
    resource_type: 'qr_code',
    resource_id: 'prof-1234',
    details: { qr_uid: 'GHXYZ123' },
    ip_address: '10.0.0.2',
    created_at: '2026-12-06T12:00:00Z',
  },
  {
    id: 'audit-2',
    admin_id: 'admin-2',
    admin_email: 'mgr@goldenhr.in',
    action: 'user.update',
    resource_type: 'user',
    resource_id: 'user-5678',
    details: { role: 'VIEWER' },
    ip_address: '10.0.0.8',
    created_at: '2026-12-07T09:30:00Z',
  },
];

describe('Admin Panel Phase 8 — Immutable Audit Log UI', () => {
  beforeEach(() => {
    useAuthStore.getState().setSession({
      accessToken: 'test-access-token',
      refreshToken: 'test-refresh-token',
      user: {
        id: 'admin-1',
        email: 'super@goldenhr.in',
        role: 'SUPER_ADMIN',
        permissions: ['audit:read'],
      },
    });
  });

  it('AuditLogTable.tsx renders logs, handles filter changes, and triggers CSV export', async () => {
    const onExportCsv = vi.fn().mockResolvedValue(undefined);

    render(<AuditLogTable initialLogs={MOCK_LOGS} onExportCsv={onExportCsv} />);

    expect(screen.getByText('super@goldenhr.in')).toBeInTheDocument();
    expect(screen.getByText('mgr@goldenhr.in')).toBeInTheDocument();

    fireEvent.change(screen.getByLabelText('Action Filter'), {
      target: { value: 'qr.revoke' },
    });

    expect(screen.getByText('super@goldenhr.in')).toBeInTheDocument();
    expect(screen.queryByText('mgr@goldenhr.in')).not.toBeInTheDocument();

    fireEvent.click(screen.getByRole('button', { name: 'Export CSV' }));
    await waitFor(() => {
      expect(onExportCsv).toHaveBeenCalledWith(
        expect.objectContaining({ action: 'qr.revoke' }),
      );
    });
  });

  it('App sidebar includes Audit Log navigation entry', () => {
    render(<App />);
    expect(screen.getByRole('button', { name: 'Audit Log' })).toBeInTheDocument();
  });
});
