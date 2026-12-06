import apiClient from './apiClient';

export interface AdminDocumentItem {
  id: string;
  user_id: string;
  user_email: string | null;
  user_name: string | null;
  file_name: string;
  file_type: string;
  mime_type: string;
  file_size_bytes: number;
  uploaded_at: string;
}

export interface AdminDocumentListResponse {
  items: AdminDocumentItem[];
  total: number;
  page: number;
  page_size: number;
}

export interface AdminDocumentDetail extends AdminDocumentItem {
  storage_path: string;
  download_url: string;
}

export interface AdminQrItem {
  id: string;
  user_id: string;
  qr_uid: string;
  qr_is_active: boolean;
  owner_name: string | null;
  owner_email: string | null;
  scan_count: number;
  last_scanned_at: string | null;
}

export interface AdminQrListResponse {
  items: AdminQrItem[];
  total: number;
  page: number;
  page_size: number;
}

export interface AdminQrScanLocation {
  id: string;
  responder_name: string | null;
  responder_hospital: string | null;
  location_area: string | null;
  latitude: number | null;
  longitude: number | null;
  scanned_at: string;
}

export interface AdminQrStats {
  id: string;
  qr_uid: string;
  qr_is_active: boolean;
  scan_count: number;
  last_scanned_at: string | null;
  locations: AdminQrScanLocation[];
}

export interface AdminQrActionResult {
  id: string;
  qr_uid: string;
  qr_is_active: boolean;
  message: string;
}

export async function fetchAdminDocuments(params?: {
  page?: number;
  page_size?: number;
  file_type?: string;
  search?: string;
  start_date?: string;
  end_date?: string;
}): Promise<AdminDocumentListResponse> {
  const res = await apiClient.get<AdminDocumentListResponse>('/admin/documents', { params });
  return res.data;
}

export async function fetchAdminDocumentDetail(
  documentId: string,
): Promise<AdminDocumentDetail> {
  const res = await apiClient.get<AdminDocumentDetail>(`/admin/documents/${documentId}`);
  return res.data;
}

export async function deleteAdminDocument(documentId: string): Promise<void> {
  await apiClient.delete(`/admin/documents/${documentId}`);
}

export async function fetchAdminQrCodes(params?: {
  page?: number;
  page_size?: number;
  search?: string;
  active_only?: boolean;
}): Promise<AdminQrListResponse> {
  const res = await apiClient.get<AdminQrListResponse>('/admin/qr', { params });
  return res.data;
}

export async function revokeAdminQr(qrId: string): Promise<AdminQrActionResult> {
  const res = await apiClient.post<AdminQrActionResult>(`/admin/qr/${qrId}/revoke`);
  return res.data;
}

export async function regenerateAdminQr(qrId: string): Promise<AdminQrActionResult> {
  const res = await apiClient.post<AdminQrActionResult>(`/admin/qr/${qrId}/regenerate`);
  return res.data;
}

export async function fetchAdminQrStats(qrId: string): Promise<AdminQrStats> {
  const res = await apiClient.get<AdminQrStats>(`/admin/qr/${qrId}/stats`);
  return res.data;
}
