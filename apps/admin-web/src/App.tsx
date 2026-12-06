import { lazy, Suspense, useEffect, useState } from 'react';
import { CssBaseline, ThemeProvider } from '@mui/material';
import { MemoryRouter, Navigate, Route, Routes, useInRouterContext } from 'react-router-dom';
import AdminLayout from './layouts/AdminLayout';
import DashboardOverview from './pages/Dashboard/DashboardOverview';
import { TenantItem } from './pages/Tenants/types';
import { AdminRole, useAdminStore } from './store/adminStore';
import { goldenHourAdminTheme } from './theme/muiTheme';

const ForumThreadList = lazy(() => import('./pages/Forum/ForumThreadList'));
const ForumThreadDetail = lazy(() => import('./pages/Forum/ForumThreadDetail'));
const TenantList = lazy(() => import('./pages/Tenants/TenantList'));
const TenantCreate = lazy(() => import('./pages/Tenants/TenantCreate'));
const TenantDetail = lazy(() => import('./pages/Tenants/TenantDetail'));
const ReportGenerator = lazy(() => import('./pages/Reports/ReportGenerator'));

interface AppProps {
  initialRole?: AdminRole;
  initialTenants?: TenantItem[];
  initialRoute?: string;
}

function AdminRoutes({
  initialRole = 'SUPER_ADMIN',
  initialTenants,
}: Pick<AppProps, 'initialRole' | 'initialTenants'>) {
  const [selectedThreadId, setSelectedThreadId] = useState<string | null>(null);
  const [selectedTenant, setSelectedTenant] = useState<TenantItem | null>(null);
  const [isCreatingTenant, setIsCreatingTenant] = useState(false);

  const tenants = useAdminStore((s) => s.tenants);
  const setTenants = useAdminStore((s) => s.setTenants);
  const userRole = useAdminStore((s) => s.userRole);
  const setUserRole = useAdminStore((s) => s.setUserRole);
  const activeTenantContextId = useAdminStore((s) => s.activeTenantContextId);
  const fetchHealth = useAdminStore((s) => s.fetchHealth);

  useEffect(() => {
    setUserRole(initialRole);
  }, [initialRole, setUserRole]);

  useEffect(() => {
    setTenants(initialTenants);
  }, [initialTenants, setTenants]);

  useEffect(() => {
    void fetchHealth();
  }, [fetchHealth]);

  const resetViewSelections = () => {
    setSelectedThreadId(null);
    setSelectedTenant(null);
    setIsCreatingTenant(false);
  };

  return (
    <AdminLayout onNavigateReset={resetViewSelections}>
      <Suspense
        fallback={<div style={{ color: '#94A3B8', fontSize: '14px' }}>Loading module...</div>}
      >
        <Routes>
          <Route path="/" element={<DashboardOverview />} />
          <Route
            path="/forum"
            element={
              selectedThreadId ? (
                <ForumThreadDetail
                  threadId={selectedThreadId}
                  onBack={() => setSelectedThreadId(null)}
                />
              ) : (
                <ForumThreadList onSelectThread={(id) => setSelectedThreadId(id)} />
              )
            }
          />
          <Route
            path="/tenants"
            element={
              userRole === 'SUPER_ADMIN' ? (
                isCreatingTenant ? (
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
                      setTenants((prev) => prev?.map((t) => (t.id === updated.id ? updated : t)));
                    }}
                  />
                ) : (
                  <TenantList
                    tenants={tenants}
                    onCreateTenant={() => setIsCreatingTenant(true)}
                    onSelectTenant={(tenant) => setSelectedTenant(tenant)}
                  />
                )
              ) : (
                <Navigate to="/" replace />
              )
            }
          />
          <Route
            path="/reports"
            element={
              <ReportGenerator
                tenantId={activeTenantContextId !== 'all' ? activeTenantContextId : undefined}
              />
            }
          />
          <Route path="*" element={<Navigate to="/" replace />} />
        </Routes>
      </Suspense>
    </AdminLayout>
  );
}

export default function App({
  initialRole = 'SUPER_ADMIN',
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
