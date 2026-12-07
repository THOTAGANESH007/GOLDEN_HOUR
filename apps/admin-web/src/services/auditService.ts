import { saveAs } from 'file-saver';
import apiClient from './apiClient';

export interface AdminAuditItem {
  id: string;
  admin_id?: string | null;
  admin_email?: string | null;
  action: string;
  resource_type: string;
  resource_id?: string | null;
  details: Record<string, unknown>;
  ip_address?: string | null;
  user_agent?: string | null;
  created_at: string;
}

export interface AdminAuditListResponse {
  items: AdminAuditItem[];
  total: number;
  page: number;
  page_size: number;
}

export interface AuditFilterParams {
  page?: number;
  page_size?: number;
  start_date?: string;
  end_date?: string;
  action?: string;
  user?: string;
}

export async function fetchAdminAuditLogs(
  params?: AuditFilterParams,
): Promise<AdminAuditListResponse> {
  const cleanParams: Record<string, string | number> = {};
  if (params?.page) cleanParams.page = params.page;
  if (params?.page_size) cleanParams.page_size = params.page_size;
  if (params?.start_date) cleanParams.start_date = params.start_date;
  if (params?.end_date) cleanParams.end_date = params.end_date;
  if (params?.action && params.action !== 'ALL') cleanParams.action = params.action;
  if (params?.user && params.user.trim()) cleanParams.user = params.user.trim();

  const res = await apiClient.get<AdminAuditListResponse>('/admin/audit', {
    params: cleanParams,
  });
  return res.data;
}

export async function downloadAuditLogsCsv(
  params?: AuditFilterParams,
  saveFn: (blob: Blob, filename: string) => void = saveAs,
): Promise<void> {
  const cleanParams: Record<string, string> = { format: 'csv' };
  if (params?.start_date) cleanParams.start_date = params.start_date;
  if (params?.end_date) cleanParams.end_date = params.end_date;
  if (params?.action && params.action !== 'ALL') cleanParams.action = params.action;
  if (params?.user && params.user.trim()) cleanParams.user = params.user.trim();

  const res = await apiClient.get<Blob>('/admin/audit/export', {
    params: cleanParams,
    responseType: 'blob',
  });
  saveFn(res.data, 'golden_hour_audit_log.csv');
}
