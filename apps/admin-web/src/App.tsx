import { lazy, Suspense, useEffect, useState } from 'react';
import { CssBaseline, ThemeProvider } from '@mui/material';
import { MemoryRouter, Navigate, Route, Routes, useInRouterContext } from 'react-router-dom';
import ProtectedRoute from './components/ProtectedRoute';
import RequireRole from './components/RequireRole';
import AdminLayout from './layouts/AdminLayout';
import Dashboard from './pages/Dashboard/Dashboard';
import Login from './pages/Login';
import { TenantItem } from './pages/Tenants/types';
import { AdminRole, useAdminStore } from './store/adminStore';
import { useAuthStore } from './store/authStore';
import { goldenHourAdminTheme } from './theme/muiTheme';

const ForumThreadList = lazy(() => import('./pages/Forum/ForumThreadList'));
const ForumThreadDetail = lazy(() => import('./pages/Forum/ForumThreadDetail'));
const UserList = lazy(() => import('./pages/Users/UserList'));
const UserDetail = lazy(() => import('./pages/Users/UserDetail'));
const DocumentList = lazy(() => import('./pages/Documents/DocumentList'));
const DocumentDetail = lazy(() => import('./pages/Documents/DocumentDetail'));
const QrManager = lazy(() => import('./pages/QR/QrManager'));
const QrDetail = lazy(() => import('./pages/QR/QrDetail'));
const NotificationsPage = lazy(() => import('./pages/Notifications/NotificationsPage'));
const TenantList = lazy(() => import('./pages/Tenants/TenantList'));
const TenantCreate = lazy(() => import('./pages/Tenants/TenantCreate'));
const TenantDetail = lazy(() => import('./pages/Tenants/TenantDetail'));
const ReportGenerator = lazy(() => import('./pages/Reports/ReportGenerator'));
const AuditLogTable = lazy(() => import('./pages/AuditLog/AuditLogTable'));
const SettingsPanel = lazy(() => import('./pages/Settings/SettingsPanel'));

interface AppProps {
  initialRole?: AdminRole;
  initialTenants?: TenantItem[];
  initialRoute?: string;
}

function AdminRoutes({
  initialRole,
  initialTenants,
}: Pick<AppProps, 'initialRole' | 'initialTenants'>) {
  const [selectedThreadId, setSelectedThreadId] = useState<string | null>(null);
  const [selectedUserId, setSelectedUserId] = useState<string | null>(null);
  const [selectedDocumentId, setSelectedDocumentId] = useState<string | null>(null);
  const [selectedQrId, setSelectedQrId] = useState<string | null>(null);
  const [selectedTenant, setSelectedTenant] = useState<TenantItem | null>(null);
  const [isCreatingTenant, setIsCreatingTenant] = useState(false);

  const tenants = useAdminStore((s) => s.tenants);
  const setTenants = useAdminStore((s) => s.setTenants);
  const setUserRole = useAdminStore((s) => s.setUserRole);
  const activeTenantContextId = useAdminStore((s) => s.activeTenantContextId);
  const fetchHealth = useAdminStore((s) => s.fetchHealth);
  const setUserRoleOverride = useAuthStore((s) => s.setUserRoleOverride);

  useEffect(() => {
    if (initialRole) {
      setUserRole(initialRole);
      setUserRoleOverride(initialRole);
    }
  }, [initialRole, setUserRole, setUserRoleOverride]);

  useEffect(() => {
    setTenants(initialTenants);
  }, [initialTenants, setTenants]);

  useEffect(() => {
    void fetchHealth();
  }, [fetchHealth]);

  const resetViewSelections = () => {
    setSelectedThreadId(null);
    setSelectedUserId(null);
    setSelectedDocumentId(null);
    setSelectedQrId(null);
    setSelectedTenant(null);
    setIsCreatingTenant(false);
  };

  const withLayout = (element: JSX.Element) => (
    <ProtectedRoute>
      <AdminLayout onNavigateReset={resetViewSelections}>
        <Suspense
          fallback={<div style={{ color: '#94A3B8', fontSize: '14px' }}>Loading module...</div>}
        >
          {element}
        </Suspense>
      </AdminLayout>
    </ProtectedRoute>
  );

  return (
    <Routes>
      <Route path="/login" element={<Login />} />
      <Route path="/" element={withLayout(<Dashboard />)} />
      <Route
        path="/users"
        element={withLayout(
          <RequireRole allowedRoles={['SUPER_ADMIN', 'MANAGER']}>
            {selectedUserId ? (
              <UserDetail
                userId={selectedUserId}
                onBack={() => setSelectedUserId(null)}
              />
            ) : (
              <UserList onSelectUser={(id) => setSelectedUserId(id)} />
            )}
          </RequireRole>,
        )}
      />
      <Route
        path="/documents"
        element={withLayout(
          selectedDocumentId ? (
            <DocumentDetail
              documentId={selectedDocumentId}
              onBack={() => setSelectedDocumentId(null)}
            />
          ) : (
            <DocumentList onSelectDocument={(id) => setSelectedDocumentId(id)} />
          ),
        )}
      />
      <Route
        path="/qr"
        element={withLayout(
          selectedQrId ? (
            <QrDetail qrId={selectedQrId} onBack={() => setSelectedQrId(null)} />
          ) : (
            <QrManager onSelectQr={(item) => setSelectedQrId(item.id)} />
          ),
        )}
      />
      <Route
        path="/notifications"
        element={withLayout(
          <RequireRole allowedRoles={['SUPER_ADMIN', 'MANAGER']}>
            <NotificationsPage />
          </RequireRole>,
        )}
      />
      <Route
        path="/forum"
        element={withLayout(
          selectedThreadId ? (
            <ForumThreadDetail
              threadId={selectedThreadId}
              onBack={() => setSelectedThreadId(null)}
            />
          ) : (
            <ForumThreadList onSelectThread={(id) => setSelectedThreadId(id)} />
          ),
        )}
      />
      <Route
        path="/tenants"
        element={withLayout(
          <RequireRole allowedRoles={['SUPER_ADMIN']}>
            {isCreatingTenant ? (
              <TenantCreate
                onCancel={() => setIsCreatingTenant(false)}
                onCreated={(created) => {
                  setTenants((prev) => [created, ...(prev ?? [])]);
                  setIsCreatingTenant(false);
                }}
              />
            ) : selectedTenant ? (
              <TenantDetail
                tenant={selectedTenant}
                onBack={() => setSelectedTenant(null)}
                onUpdated={(updated) => {
                  setSelectedTenant(updated);
                  setTenants((prev) =>
                    prev?.map((t) => (t.id === updated.id ? updated : t)),
                  );
                }}
              />
            ) : (
              <TenantList
                tenants={tenants}
                onCreateTenant={() => setIsCreatingTenant(true)}
                onSelectTenant={(tenant) => setSelectedTenant(tenant)}
              />
            )}
          </RequireRole>,
        )}
      />
      <Route
        path="/reports"
        element={withLayout(
          <ReportGenerator
            tenantId={activeTenantContextId !== 'all' ? activeTenantContextId : undefined}
          />,
        )}
      />
      <Route path="/audit" element={withLayout(<AuditLogTable />)} />
      <Route
        path="/settings"
        element={withLayout(
          <RequireRole allowedRoles={['SUPER_ADMIN']}>
            <SettingsPanel />
          </RequireRole>,
        )}
      />
      <Route path="*" element={<Navigate to="/" replace />} />
    </Routes>
  );
}

export default function App({
  initialRole,
  initialTenants,
  initialRoute = '/',
}: AppProps) {
  const inRouterContext = useInRouterContext();

  const content = <AdminRoutes initialRole={initialRole} initialTenants={initialTenants} />;

  return (
    <ThemeProvider theme={goldenHourAdminTheme}>
      <CssBaseline />
      {inRouterContext ? (
        content
      ) : (
        <MemoryRouter initialEntries={[initialRoute]}>{content}</MemoryRouter>
      )}
    </ThemeProvider>
  );
}
