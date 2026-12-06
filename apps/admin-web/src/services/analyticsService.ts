import apiClient from './apiClient';

export interface TopScannedQr {
  qr_uid: string;
  scan_count: number;
}

export interface AnalyticsOverview {
  total_users: number;
  active_users: number;
  new_registrations_7d: number;
  sos_today: number;
  active_qrs: number;
  total_scans_30d: number;
  top_scanned_qrs: TopScannedQr[];
  cached?: boolean;
}

export interface DailyCountPoint {
  date: string;
  count: number;
}

export interface SosStatsResponse {
  days: number;
  total_sos: number;
  series: DailyCountPoint[];
  cached?: boolean;
}

export interface UserStatsResponse {
  days: number;
  total_users: number;
  active_users: number;
  new_in_period: number;
  series: DailyCountPoint[];
  cached?: boolean;
}

export interface HeatmapPoint {
  latitude: number;
  longitude: number;
  weight: number;
  location_area: string | null;
}

export interface ScanHeatmapResponse {
  days: number;
  total_points: number;
  points: HeatmapPoint[];
  cached?: boolean;
}

export async function fetchAnalyticsOverview(): Promise<AnalyticsOverview> {
  const res = await apiClient.get<AnalyticsOverview>('/admin/analytics/overview');
  return res.data;
}

export async function fetchSosStats(days = 30): Promise<SosStatsResponse> {
  const res = await apiClient.get<SosStatsResponse>('/admin/analytics/sos-stats', {
    params: { days },
  });
  return res.data;
}

export async function fetchUserStats(days = 30): Promise<UserStatsResponse> {
  const res = await apiClient.get<UserStatsResponse>('/admin/analytics/user-stats', {
    params: { days },
  });
  return res.data;
}

export async function fetchScanHeatmap(days = 30): Promise<ScanHeatmapResponse> {
  const res = await apiClient.get<ScanHeatmapResponse>('/admin/analytics/scan-heatmap', {
    params: { days },
  });
  return res.data;
}
