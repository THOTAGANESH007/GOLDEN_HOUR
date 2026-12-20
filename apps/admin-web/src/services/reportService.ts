import { saveAs } from 'file-saver';
import { API_BASE_URL } from './apiClient';

export type ReportType = 'sos' | 'response-times' | 'users' | 'devices';
export type ExportFormat = 'csv' | 'xlsx';

export interface ReportDownloadOptions {
  reportType: ReportType;
  format: ExportFormat;
  start?: string;
  end?: string;
  apiBaseUrl?: string;
  authToken?: string;
  tenantId?: string;
  saveFn?: (blob: Blob, filename: string) => void;
}

const DEFAULT_FILENAMES: Record<ReportType, string> = {
  sos: 'golden_hour_sos_report',
  'response-times': 'golden_hour_response_times',
  users: 'golden_hour_user_growth',
  devices: 'golden_hour_device_stats',
};

export function buildReportUrl(options: {
  reportType: ReportType;
  format: ExportFormat;
  start?: string;
  end?: string;
  apiBaseUrl?: string;
}): string {
  const base = (options.apiBaseUrl ?? API_BASE_URL).replace(/\/$/, '');
  const params = new URLSearchParams();
  params.set('format', options.format);
  if (options.start && options.start.trim()) {
    params.set('start', options.start.trim());
  }
  if (options.end && options.end.trim()) {
    params.set('end', options.end.trim());
  }
  return `${base}/admin/reports/${options.reportType}?${params.toString()}`;
}

export async function downloadAdminReport(
  options: ReportDownloadOptions
): Promise<string> {
  const url = buildReportUrl(options);
  const headers: Record<string, string> = {};
  if (options.authToken) {
    headers.Authorization = `Bearer ${options.authToken}`;
  }
  if (options.tenantId) {
    headers['X-Tenant-ID'] = options.tenantId;
  }

  const res = await fetch(url, { headers });
  if (!res.ok) {
    const errText = await res.text().catch(() => '');
    throw new Error(errText || `Export failed (HTTP ${res.status})`);
  }

  const blob = await res.blob();
  const filename = `${DEFAULT_FILENAMES[options.reportType]}.${options.format}`;
  const save = options.saveFn ?? saveAs;
  save(blob, filename);
  return filename;
}

