import '@testing-library/jest-dom/vitest';
import { fireEvent, render, screen, waitFor, within } from '@testing-library/react';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import App from '../../App';
import { AdminDocumentDetail, AdminDocumentItem, AdminQrItem, AdminQrStats } from '../../services/documentQrService';
import { useAuthStore } from '../../store/authStore';
import QrDetail from '../QR/QrDetail';
import QrManager from '../QR/QrManager';
import DocumentDetail from './DocumentDetail';
import DocumentList from './DocumentList';

const MOCK_DOCS: AdminDocumentItem[] = [
  {
    id: 'doc-1',
    user_id: 'u-1',
    user_email: 'ravi@goldenhr.in',
    user_name: 'Ravi Kumar',
    file_name: 'blood_panel.pdf',
    file_type: 'lab_report',
    mime_type: 'application/pdf',
    file_size_bytes: 4096,
    uploaded_at: '2026-12-03T09:30:00Z',
  },
  {
    id: 'doc-2',
    user_id: 'u-2',
    user_email: 'maya@goldenhr.in',
    user_name: 'Maya Patel',
    file_name: 'prescription_rx.png',
    file_type: 'prescription',
    mime_type: 'image/png',
    file_size_bytes: 8192,
    uploaded_at: '2026-12-04T14:00:00Z',
  },
];

const MOCK_DOC_DETAIL: AdminDocumentDetail = {
  ...MOCK_DOCS[1],
  storage_path: 'u-2/prescription_rx.png',
  download_url: 'https://cdn.example.com/u-2/prescription_rx.png',
};

const MOCK_QR_ITEMS: AdminQrItem[] = [
  {
    id: 'prof-1',
    user_id: 'u-1',
    qr_uid: 'GHACTIVE1',
    qr_is_active: true,
    owner_name: 'Ravi Kumar',
    owner_email: 'ravi@goldenhr.in',
    scan_count: 3,
    last_scanned_at: '2026-12-05T11:20:00Z',
  },
  {
    id: 'prof-2',
    user_id: 'u-2',
    qr_uid: 'GHREVOKD2',
    qr_is_active: false,
    owner_name: 'Maya Patel',
    owner_email: 'maya@goldenhr.in',
    scan_count: 0,
    last_scanned_at: null,
  },
];

const MOCK_QR_STATS: AdminQrStats = {
  id: 'prof-1',
  qr_uid: 'GHACTIVE1',
  qr_is_active: true,
  scan_count: 1,
  last_scanned_at: '2026-12-05T11:20:00Z',
  locations: [
    {
      id: 'scan-1',
      responder_name: 'Paramedic Arjun',
      responder_hospital: 'Apollo ER',
      location_area: 'Bengaluru',
      latitude: 12.9716,
      longitude: 77.5946,
      scanned_at: '2026-12-05T11:20:00Z',
    },
  ],
};

describe('Admin Panel Phase 4 — Document & QR Management UI', () => {
  beforeEach(() => {
    useAuthStore.getState().setSession({
      accessToken: 'test-access-token',
      refreshToken: 'test-refresh-token',
      user: {
        id: 'admin-1',
        email: 'admin@goldenhr.in',
        role: 'SUPER_ADMIN',
        permissions: ['documents:read', 'documents:delete', 'qr:manage'],
      },
    });
  });

  it('DocumentList.tsx renders mock documents and filters by type and search', () => {
    render(<DocumentList initialDocuments={MOCK_DOCS} onSelectDocument={() => { }} />);

    expect(screen.getByText('blood_panel.pdf')).toBeInTheDocument();
    expect(screen.getByText('prescription_rx.png')).toBeInTheDocument();

    fireEvent.change(screen.getByLabelText('Document Type'), {
      target: { value: 'prescription' },
    });

    expect(screen.queryByText('blood_panel.pdf')).not.toBeInTheDocument();
    expect(screen.getByText('prescription_rx.png')).toBeInTheDocument();
  });

  it('DocumentDetail.tsx displays preview image and download link', () => {
    render(
      <DocumentDetail
        documentId="doc-2"
        initialDetail={MOCK_DOC_DETAIL}
        onBack={() => { }}
      />,
    );

    expect(screen.getByText('prescription_rx.png')).toBeInTheDocument();
    expect(screen.getByAltText('prescription_rx.png')).toBeInTheDocument();
    const dl = screen.getByRole('link', { name: 'Download' });
    expect(dl).toHaveAttribute('href', MOCK_DOC_DETAIL.download_url);
  });

  it('QrManager.tsx renders Active and Revoked status badges and scan counts', () => {
    render(<QrManager initialQrCodes={MOCK_QR_ITEMS} onSelectQr={() => { }} />);

    const table = within(screen.getByRole('table', { name: 'QR codes table' }));
    expect(table.getByText('GHACTIVE1')).toBeInTheDocument();
    expect(table.getByText('GHREVOKD2')).toBeInTheDocument();
    expect(table.getByText('Active')).toBeInTheDocument();
    expect(table.getByText('Revoked')).toBeInTheDocument();
    expect(table.getByText('3')).toBeInTheDocument();
  });

  it('QrDetail.tsx renders QR SVG, scan history, and invokes revoke/regenerate handlers', async () => {
    const onRevoke = vi.fn().mockResolvedValue({
      id: 'prof-1',
      qr_uid: 'GHACTIVE1',
      qr_is_active: false,
      message: 'revoked',
    });
    const onRegenerate = vi.fn().mockResolvedValue({
      id: 'prof-1',
      qr_uid: 'GHNEW9999',
      qr_is_active: true,
      message: 'regenerated',
    });

    render(
      <QrDetail
        qrId="prof-1"
        initialStats={MOCK_QR_STATS}
        onBack={() => { }}
        onRevoke={onRevoke}
        onRegenerate={onRegenerate}
      />,
    );

    expect(screen.getByLabelText('QR Code GHACTIVE1')).toBeInTheDocument();
    expect(screen.getByText('Bengaluru')).toBeInTheDocument();

    fireEvent.click(screen.getByRole('button', { name: 'Revoke QR' }));
    await waitFor(() => expect(onRevoke).toHaveBeenCalledWith('prof-1'));
    expect(screen.getByText('Revoked')).toBeInTheDocument();

    fireEvent.click(screen.getByRole('button', { name: 'Regenerate UID' }));
    await waitFor(() => expect(onRegenerate).toHaveBeenCalledWith('prof-1'));
    expect(screen.getByText('UID: GHNEW9999')).toBeInTheDocument();
  });

  it('App sidebar includes Documents and QR Codes entries', () => {
    render(<App />);
    expect(screen.getByRole('button', { name: 'Documents' })).toBeInTheDocument();
    expect(screen.getByRole('button', { name: 'QR Codes' })).toBeInTheDocument();
  });
});
