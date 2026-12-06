import apiClient from './apiClient';

export interface AdminUserItem {
  id: string;
  email: string | null;
  phone: string | null;
  full_name: string | null;
  role: string;
  is_active: boolean;
  deleted_at?: string | null;
  tenant_id?: string | null;
  created_at: string;
}

export interface AdminUserListResponse {
  items: AdminUserItem[];
  total: number;
  page: number;
  page_size: number;
}

export interface AdminUserStats {
  total_users: number;
  active_users: number;
  new_this_week: number;
  soft_deleted_users?: number;
}

export interface AdminProfileSummary {
  id: string;
  full_name: string | null;
  blood_group: string | null;
  qr_uid: string | null;
  qr_is_active: boolean;
  allergies: string[];
  chronic_conditions: string[];
  wizard_completed: boolean;
}

export interface AdminContactSummary {
  id: string;
  name: string;
  relation: string;
  phone: string;
  notify_on_scan: boolean;
}

export interface AdminDocumentSummary {
  id: string;
  file_name: string;
  file_type: string;
  mime_type: string;
  file_size_bytes: number;
  uploaded_at: string;
}

export interface AdminUserDetail {
  id: string;
  email: string | null;
  phone: string | null;
  role: string;
  is_active: boolean;
  deleted_at?: string | null;
  consent_given: boolean;
  consent_timestamp?: string | null;
  tenant_id?: string | null;
  created_at: string;
  profile: AdminProfileSummary | null;
  emergency_contacts: AdminContactSummary[];
  documents: AdminDocumentSummary[];
}

export interface AdminUserUpdatePayload {
  role?: string;
  is_active?: boolean;
}

export async function fetchUsers(params?: {
  page?: number;
  page_size?: number;
  search?: string;
  role?: string;
  is_active?: boolean;
}): Promise<AdminUserListResponse> {
  const res = await apiClient.get<AdminUserListResponse>('/admin/users', { params });
  return res.data;
}

export async function fetchUserStats(): Promise<AdminUserStats> {
  const res = await apiClient.get<AdminUserStats>('/admin/users/stats');
  return res.data;
}

export async function fetchUserDetail(userId: string): Promise<AdminUserDetail> {
  const res = await apiClient.get<AdminUserDetail>(`/admin/users/${userId}`);
  return res.data;
}

export async function updateAdminUser(
  userId: string,
  payload: AdminUserUpdatePayload,
): Promise<AdminUserItem> {
  const res = await apiClient.patch<AdminUserItem>(`/admin/users/${userId}`, payload);
  return res.data;
}

export async function softDeleteAdminUser(userId: string): Promise<void> {
  await apiClient.delete(`/admin/users/${userId}`);
}
