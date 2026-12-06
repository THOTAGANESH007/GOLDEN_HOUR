import apiClient from './apiClient';
import { AdminAuthUser, useAuthStore } from '../store/authStore';

export interface AdminAuthResponse {
  access_token: string;
  refresh_token: string;
  token_type: string;
  user: AdminAuthUser;
}

export async function loginAdmin(
  email: string,
  password: string,
): Promise<AdminAuthResponse> {
  const response = await apiClient.post<AdminAuthResponse>('/admin/auth/login', {
    email,
    password,
  });
  const data = response.data;
  useAuthStore.getState().setSession({
    accessToken: data.access_token,
    refreshToken: data.refresh_token,
    user: data.user,
  });
  return data;
}

export async function refreshAdminToken(
  refreshToken: string,
): Promise<AdminAuthResponse> {
  const response = await apiClient.post<AdminAuthResponse>('/admin/auth/refresh', {
    refresh_token: refreshToken,
  });
  const data = response.data;
  useAuthStore.getState().setSession({
    accessToken: data.access_token,
    refreshToken: data.refresh_token,
    user: data.user,
  });
  return data;
}

export async function logoutAdmin(): Promise<void> {
  try {
    if (useAuthStore.getState().accessToken) {
      await apiClient.post('/admin/auth/logout');
    }
  } finally {
    useAuthStore.getState().clearSession();
  }
}
