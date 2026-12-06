import apiClient from './apiClient';

export interface AdminPushPayload {
  title: string;
  body: string;
  category: string;
  target_user_ids: string[];
  broadcast_all: boolean;
}

export interface AdminNotificationLog {
  id: string;
  admin_id?: string | null;
  tenant_id?: string | null;
  title: string;
  body: string;
  category: string;
  recipient_user_ids: string[];
  broadcast_all: boolean;
  target_count: number;
  sent_count: number;
  failed_count: number;
  delivery_status: string;
  created_at: string;
}

export interface AdminNotificationHistoryResponse {
  items: AdminNotificationLog[];
  total: number;
  page: number;
  page_size: number;
}

export async function sendAdminPushNotification(
  payload: AdminPushPayload,
): Promise<AdminNotificationLog> {
  const res = await apiClient.post<AdminNotificationLog>('/admin/notifications/push', payload);
  return res.data;
}

export async function fetchAdminNotificationHistory(
  page = 1,
  pageSize = 20,
): Promise<AdminNotificationHistoryResponse> {
  const res = await apiClient.get<AdminNotificationHistoryResponse>(
    '/admin/notifications/history',
    { params: { page, page_size: pageSize } },
  );
  return res.data;
}

export async function fetchAdminNotificationDetail(
  notificationId: string,
): Promise<AdminNotificationLog> {
  const res = await apiClient.get<AdminNotificationLog>(
    `/admin/notifications/${notificationId}`,
  );
  return res.data;
}
