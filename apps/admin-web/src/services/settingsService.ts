import apiClient from './apiClient';

export interface SystemSettingItem {
  id: string;
  key: string;
  value: string;
  value_type: 'bool' | 'int' | 'string' | string;
  description?: string | null;
  updated_at: string;
}

export interface SystemSettingListResponse {
  items: SystemSettingItem[];
}

export async function fetchAdminSettings(): Promise<SystemSettingItem[]> {
  const res = await apiClient.get<SystemSettingListResponse>('/admin/settings');
  return res.data.items;
}

export async function updateAdminSetting(
  key: string,
  value: string | boolean | number,
): Promise<SystemSettingItem> {
  const res = await apiClient.put<SystemSettingItem>(`/admin/settings/${key}`, { value });
  return res.data;
}
