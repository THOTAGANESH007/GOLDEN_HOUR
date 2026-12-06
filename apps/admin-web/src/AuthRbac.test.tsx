import '@testing-library/jest-dom/vitest';
import { fireEvent, render, screen, waitFor } from '@testing-library/react';
import { AxiosHeaders, type AxiosAdapter, type InternalAxiosRequestConfig } from 'axios';
import { MemoryRouter, Route, Routes } from 'react-router-dom';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import App from './App';
import RequireRole from './components/RequireRole';
import Login from './pages/Login';
import apiClient from './services/apiClient';
import { useAuthStore } from './store/authStore';

describe('Admin Panel Phase 2 — Authentication, RBAC Guards & 401 Refresh', () => {
  const defaultAdapter = apiClient.defaults.adapter;

  beforeEach(() => {
    useAuthStore.getState().clearSession();
    vi.restoreAllMocks();
  });

  afterEach(() => {
    apiClient.defaults.adapter = defaultAdapter;
  });

  it('auto-redirects unauthenticated users from protected route to Login page', async () => {
    render(<App initialRoute="/" />);
    expect(await screen.findByText('Sign in to your account')).toBeInTheDocument();
    expect(screen.getByLabelText(/Email Address/i)).toBeInTheDocument();
  });

  it('Login.tsx renders form, displays error on 401, and submits valid login', async () => {
    const mockLogin = vi
      .fn()
      .mockRejectedValueOnce({
        response: { data: { detail: 'Invalid email or password' } },
      })
      .mockImplementationOnce(async () => {
        useAuthStore.getState().setSession({
          accessToken: 'jwt-access-123',
          refreshToken: 'jwt-refresh-123',
          user: {
            id: 'u-1',
            email: 'super@goldenhr.in',
            role: 'SUPER_ADMIN',
            permissions: ['roles:manage'],
          },
        });
      });

    render(
      <MemoryRouter initialEntries={['/login']}>
        <Routes>
          <Route path="/login" element={<Login onLogin={mockLogin} />} />
          <Route path="/" element={<div>Dashboard Home Mock</div>} />
        </Routes>
      </MemoryRouter>,
    );

    fireEvent.change(screen.getByLabelText(/Email Address/i), {
      target: { value: 'super@goldenhr.in' },
    });
    fireEvent.change(screen.getByLabelText(/^Password/i), {
      target: { value: 'wrong-pw' },
    });
    fireEvent.click(screen.getByRole('button', { name: 'Sign In' }));

    expect(await screen.findByRole('alert')).toHaveTextContent('Invalid email or password');

    fireEvent.change(screen.getByLabelText(/^Password/i), {
      target: { value: 'StrongPass!1' },
    });
    fireEvent.click(screen.getByRole('button', { name: 'Sign In' }));

    await waitFor(() => {
      expect(mockLogin).toHaveBeenCalledWith('super@goldenhr.in', 'StrongPass!1');
      expect(screen.getByText('Dashboard Home Mock')).toBeInTheDocument();
    });
  });

  it('RequireRole redirects VIEWER away from SUPER_ADMIN routes and allows SUPER_ADMIN', () => {
    useAuthStore.getState().setSession({
      accessToken: 'tok-viewer',
      refreshToken: 'ref-viewer',
      user: {
        id: 'u-viewer',
        email: 'viewer@goldenhr.in',
        role: 'VIEWER',
        permissions: ['users:read'],
      },
    });

    const { unmount } = render(
      <MemoryRouter initialEntries={['/restricted']}>
        <Routes>
          <Route path="/" element={<div>Fallback Home Page</div>} />
          <Route
            path="/restricted"
            element={
              <RequireRole allowedRoles={['SUPER_ADMIN']}>
                <div>Super Admin Vault</div>
              </RequireRole>
            }
          />
        </Routes>
      </MemoryRouter>,
    );

    expect(screen.getByText('Fallback Home Page')).toBeInTheDocument();
    expect(screen.queryByText('Super Admin Vault')).not.toBeInTheDocument();
    unmount();

    useAuthStore.getState().setSession({
      accessToken: 'tok-super',
      refreshToken: 'ref-super',
      user: {
        id: 'u-super',
        email: 'super@goldenhr.in',
        role: 'SUPER_ADMIN',
        permissions: ['roles:manage'],
      },
    });

    render(
      <MemoryRouter initialEntries={['/restricted']}>
        <Routes>
          <Route path="/" element={<div>Fallback Home Page</div>} />
          <Route
            path="/restricted"
            element={
              <RequireRole allowedRoles={['SUPER_ADMIN']}>
                <div>Super Admin Vault</div>
              </RequireRole>
            }
          />
        </Routes>
      </MemoryRouter>,
    );

    expect(screen.getByText('Super Admin Vault')).toBeInTheDocument();
  });

  it('Axios interceptor refreshes access token on 401 and retries original request', async () => {
    useAuthStore.getState().setSession({
      accessToken: 'expired-access-token',
      refreshToken: 'valid-refresh-token',
      user: {
        id: 'u-mgr',
        email: 'manager@goldenhr.in',
        role: 'MANAGER',
        permissions: ['users:read'],
      },
    });

    const observedAuthHeaders: string[] = [];

    const mockAdapter: AxiosAdapter = async (config: InternalAxiosRequestConfig) => {
      const url = config.url ?? '';
      if (url.includes('/admin/auth/refresh')) {
        return {
          status: 200,
          statusText: 'OK',
          headers: new AxiosHeaders(),
          config,
          data: {
            access_token: 'fresh-access-token',
            refresh_token: 'fresh-refresh-token',
            token_type: 'bearer',
            user: {
              id: 'u-mgr',
              email: 'manager@goldenhr.in',
              role: 'MANAGER',
              permissions: ['users:read'],
            },
          },
        };
      }

      const authHeader = String(config.headers?.Authorization ?? '');
      observedAuthHeaders.push(authHeader);

      if (authHeader === 'Bearer expired-access-token') {
        const err = new Error('Unauthorized') as Error & {
          config: InternalAxiosRequestConfig;
          response: {
            status: number;
            statusText: string;
            headers: AxiosHeaders;
            config: InternalAxiosRequestConfig;
            data: { detail: string };
          };
        };
        err.config = config;
        err.response = {
          status: 401,
          statusText: 'Unauthorized',
          headers: new AxiosHeaders(),
          config,
          data: { detail: 'Token expired' },
        };
        throw err;
      }

      return {
        status: 200,
        statusText: 'OK',
        headers: new AxiosHeaders(),
        config,
        data: { items: ['ok'] },
      };
    };

    apiClient.defaults.adapter = mockAdapter;

    const res = await apiClient.get('/admin/protected-probe');

    expect(res.status).toBe(200);
    expect(res.data).toEqual({ items: ['ok'] });
    expect(observedAuthHeaders).toEqual([
      'Bearer expired-access-token',
      'Bearer fresh-access-token',
    ]);
    expect(useAuthStore.getState().accessToken).toBe('fresh-access-token');
    expect(useAuthStore.getState().refreshToken).toBe('fresh-refresh-token');
  });
});
