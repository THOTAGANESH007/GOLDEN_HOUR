import { render, screen, fireEvent, waitFor } from '@testing-library/react';
import '@testing-library/jest-dom';
import { describe, it, expect, vi, beforeEach, afterEach } from 'vitest';
import ReportGenerator from './ReportGenerator';
import { downloadAdminReport } from '../../services/reportService';
import App from '../../App';
import { useAuthStore } from '../../store/authStore';

describe('Admin Reports Components (Phase 7)', () => {
  const originalFetch = globalThis.fetch;

  beforeEach(() => {
    vi.restoreAllMocks();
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

  afterEach(() => {
    globalThis.fetch = originalFetch;
  });

  it('ReportGenerator triggers report download with selected type, date range, and XLSX format via file-saver', async () => {
    const mockBlob = new Blob(['mock-xlsx-bytes'], {
      type: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
    });
    const fetchSpy = vi.fn().mockResolvedValue({
      ok: true,
      blob: async () => mockBlob,
    });
    globalThis.fetch = fetchSpy as unknown as typeof fetch;

    const saveSpy = vi.fn();

    render(
      <ReportGenerator
        onDownload={(opts) =>
          downloadAdminReport({
            ...opts,
            saveFn: saveSpy,
          })
        }
      />
    );

    fireEvent.change(screen.getByLabelText('Report Type'), {
      target: { value: 'response-times' },
    });
    fireEvent.change(screen.getByLabelText('Start Date'), {
      target: { value: '2026-12-01' },
    });
    fireEvent.change(screen.getByLabelText('End Date'), {
      target: { value: '2026-12-04' },
    });
    fireEvent.change(screen.getByLabelText('Export Format'), {
      target: { value: 'xlsx' },
    });

    fireEvent.click(screen.getByRole('button', { name: 'Download Report' }));

    await waitFor(() => {
      expect(
        screen.getByText('Downloaded golden_hour_response_times.xlsx successfully.')
      ).toBeInTheDocument();
    });

    expect(fetchSpy).toHaveBeenCalledWith(
      'http://localhost:8000/api/v1/admin/reports/response-times?format=xlsx&start=2026-12-01&end=2026-12-04',
      expect.objectContaining({
        headers: { Authorization: 'Bearer test-access-token' },
      })
    );
    expect(saveSpy).toHaveBeenCalledWith(
      mockBlob,
      'golden_hour_response_times.xlsx'
    );
  });

  it('App sidebar includes Reports entry and navigates to ReportGenerator', async () => {
    render(<App />);
    const reportsBtn = screen.getByRole('button', { name: 'Reports' });
    expect(reportsBtn).toBeInTheDocument();

    fireEvent.click(reportsBtn);
    expect(await screen.findByText('Advanced Reporting & Export')).toBeInTheDocument();
  });
});

