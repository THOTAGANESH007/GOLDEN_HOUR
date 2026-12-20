import axios, { AxiosError, InternalAxiosRequestConfig } from 'axios';
import { AdminAuthUser, useAuthStore } from '../store/authStore';

export const API_BASE_URL =
  import.meta.env.VITE_API_URL || 'http://localhost:8000/api/v1';

/**
 * Bearer header for pages that call the API with fetch() instead of apiClient.
 * Uses the token passed in, or else the signed-in admin's current token.
 */
export function authHeaders(token?: string | null): Record<string, string> {
  const t = token ?? useAuthStore.getState().accessToken;
  return t ? { Authorization: `Bearer ${t}` } : {};
}

interface RetryableRequestConfig extends InternalAxiosRequestConfig {
  _retry?: boolean;
}

interface RefreshResponseBody {
  access_token: string;
  refresh_token: string;
  token_type: string;
  user: AdminAuthUser;
}

export const apiClient = axios.create({
  baseURL: API_BASE_URL,
  timeout: 15000,
  headers: {
    'Content-Type': 'application/json',
  },
});

let refreshInFlight: Promise<string | null> | null = null;

async function performTokenRefresh(): Promise<string | null> {
  const { refreshToken, setSession, clearSession } = useAuthStore.getState();
  if (!refreshToken) {
    clearSession();
    return null;
  }

  try {
    const response = await apiClient.post<RefreshResponseBody>(
      '/admin/auth/refresh',
      { refresh_token: refreshToken },
      { _retry: true } as RetryableRequestConfig,
    );
    const { access_token, refresh_token, user } = response.data;
    setSession({
      accessToken: access_token,
      refreshToken: refresh_token,
      user,
    });
    return access_token;
  } catch {
    clearSession();
    return null;
  }
}

apiClient.interceptors.request.use((config) => {
  const token = useAuthStore.getState().accessToken;
  if (token && !config.headers.Authorization) {
    config.headers.Authorization = `Bearer ${token}`;
  }
  return config;
});

apiClient.interceptors.response.use(
  (response) => response,
  async (error: AxiosError) => {
    const originalRequest = error.config as RetryableRequestConfig | undefined;
    const statusCode = error.response?.status;
    const reqUrl = originalRequest?.url ?? '';

    const isAuthEndpoint =
      reqUrl.includes('/admin/auth/login') || reqUrl.includes('/admin/auth/refresh');

    if (
      statusCode === 401 &&
      originalRequest &&
      !originalRequest._retry &&
      !isAuthEndpoint &&
      useAuthStore.getState().refreshToken
    ) {
      originalRequest._retry = true;

      if (!refreshInFlight) {
        refreshInFlight = performTokenRefresh().finally(() => {
          refreshInFlight = null;
        });
      }

      const newAccessToken = await refreshInFlight;
      if (newAccessToken) {
        originalRequest.headers.Authorization = `Bearer ${newAccessToken}`;
        return apiClient(originalRequest);
      }
    }

    return Promise.reject(error);
  },
);

export default apiClient;
