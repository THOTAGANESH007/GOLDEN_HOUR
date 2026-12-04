import { lazy, Suspense, useState, useEffect } from 'react';
import { TenantItem } from './pages/Tenants/types';

const ForumThreadList = lazy(() => import('./pages/Forum/ForumThreadList'));
const ForumThreadDetail = lazy(() => import('./pages/Forum/ForumThreadDetail'));
const TenantList = lazy(() => import('./pages/Tenants/TenantList'));
const TenantCreate = lazy(() => import('./pages/Tenants/TenantCreate'));
const TenantDetail = lazy(() => import('./pages/Tenants/TenantDetail'));
const ReportGenerator = lazy(() => import('./pages/Reports/ReportGenerator'));

interface HealthStatus {
  status: string;
  environment: string;
  version: string;
}

type AdminSection = 'dashboard' | 'forum' | 'tenants' | 'reports';
type AdminRole = 'SUPER_ADMIN' | 'TENANT_ADMIN' | 'MODERATOR';

interface AppProps {
  initialRole?: AdminRole;
  initialTenants?: TenantItem[];
}

export default function App({
  initialRole = 'SUPER_ADMIN',
  initialTenants,
}: AppProps) {
  const [health, setHealth] = useState<HealthStatus | null>(null);
  const [loading, setLoading] = useState(true);
  const [activeSection, setActiveSection] = useState<AdminSection>('dashboard');
  const [selectedThreadId, setSelectedThreadId] = useState<string | null>(null);
  const [tenants, setTenants] = useState<TenantItem[] | undefined>(initialTenants);
  const [selectedTenant, setSelectedTenant] = useState<TenantItem | null>(null);
  const [isCreatingTenant, setIsCreatingTenant] = useState(false);
  const [activeTenantContextId, setActiveTenantContextId] = useState<string>('all');
  const [userRole] = useState<AdminRole>(initialRole);

  useEffect(() => {
    const fetchHealth = async () => {
      try {
        const res = await fetch('http://localhost:8000/health');
        if (res.ok) {
          const data = await res.json();
          setHealth(data);
        } else {
          setHealth({ status: 'degraded', environment: 'local', version: '1.0.4' });
        }
      } catch {
        setHealth({ status: 'unreachable', environment: 'offline', version: '1.0.4' });
      } finally {
        setLoading(false);
      }
    };
    fetchHealth();
  }, []);

  return (
    <div style={{ minHeight: '100vh', display: 'flex', flexDirection: 'column' }}>
      {/* Top Navbar */}
      <header
        style={{
          borderBottom: '1px solid rgba(255, 255, 255, 0.1)',
          padding: '16px 32px',
          display: 'flex',
          alignItems: 'center',
          justifyContent: 'space-between',
          background: 'rgba(15, 23, 42, 0.85)',
          backdropFilter: 'blur(12px)',
        }}
      >
        <div style={{ display: 'flex', alignItems: 'center', gap: '14px' }}>
          <div
            style={{
              width: '40px',
              height: '40px',
              borderRadius: '10px',
              background: 'linear-gradient(135deg, #DC2626 0%, #991B1B 100%)',
              display: 'flex',
              alignItems: 'center',
              justifyContent: 'center',
              fontSize: '22px',
              fontWeight: 800,
            }}
          >
            GH
          </div>
          <div>
            <h1 style={{ fontSize: '18px', fontWeight: 700, letterSpacing: '-0.3px', margin: 0 }}>
              Golden Hour — Admin Portal
            </h1>
            <div style={{ fontSize: '12px', color: '#94A3B8' }}>
              Emergency Medical QR, ICE Telemetry & Community Moderation
            </div>
          </div>
        </div>

        <div style={{ display: 'flex', alignItems: 'center', gap: '16px' }}>
          <div style={{ display: 'flex', alignItems: 'center', gap: '8px' }}>
            <label
              htmlFor="tenant-context-switcher"
              style={{ fontSize: '12px', color: '#94A3B8', fontWeight: 600 }}
            >
              Tenant Scope:
            </label>
            <select
              id="tenant-context-switcher"
              aria-label="Tenant context switcher"
              value={activeTenantContextId}
              onChange={(e) => setActiveTenantContextId(e.target.value)}
              style={{
                padding: '6px 10px',
                borderRadius: '8px',
                border: '1px solid rgba(255, 255, 255, 0.15)',
                background: '#0F172A',
                color: '#F8FAFC',
                fontSize: '12px',
              }}
            >
              <option value="all">All Tenants (Global)</option>
              {(tenants ?? []).map((t) => (
                <option key={t.id} value={t.id}>
                  {t.name} ({t.domain})
                </option>
              ))}
            </select>
          </div>
          <span
            style={{
              display: 'inline-flex',
              alignItems: 'center',
              gap: '6px',
              padding: '6px 12px',
              borderRadius: '9999px',
              fontSize: '12px',
              fontWeight: 600,
              backgroundColor:
                health?.status === 'ok' || health?.status === 'healthy'
                  ? 'rgba(34, 197, 94, 0.15)'
                  : 'rgba(234, 179, 8, 0.15)',
              color:
                health?.status === 'ok' || health?.status === 'healthy'
                  ? '#4ADE80'
                  : '#FDE047',
              border: '1px solid rgba(255, 255, 255, 0.1)',
            }}
          >
            <span
              style={{
                width: '8px',
                height: '8px',
                borderRadius: '50%',
                backgroundColor:
                  health?.status === 'ok' || health?.status === 'healthy'
                    ? '#22C55E'
                    : '#EAB308',
              }}
            />
            Backend: {loading ? 'Checking...' : health?.status || 'Active'}
          </span>
          <span
            style={{
              fontSize: '11px',
              background: 'rgba(255, 255, 255, 0.08)',
              padding: '6px 10px',
              borderRadius: '6px',
              color: '#CBD5E1',
            }}
          >
            India DPDPA 2023 Compliant
          </span>
        </div>
      </header>

      {/* Body with Sidebar Navigation */}
      <div style={{ flex: 1, display: 'flex' }}>
        <aside
          aria-label="Admin Sidebar"
          style={{
            width: '220px',
            borderRight: '1px solid rgba(255, 255, 255, 0.08)',
            padding: '24px 16px',
            background: 'rgba(15, 23, 42, 0.5)',
            display: 'flex',
            flexDirection: 'column',
            gap: '8px',
          }}
        >
          <button
            type="button"
            onClick={() => {
              setActiveSection('dashboard');
              setSelectedThreadId(null);
            }}
            style={{
              textAlign: 'left',
              padding: '10px 14px',
              borderRadius: '8px',
              border: 'none',
              cursor: 'pointer',
              fontWeight: 600,
              background: activeSection === 'dashboard' ? '#DC2626' : 'transparent',
              color: '#F8FAFC',
            }}
          >
            Dashboard
          </button>
          <button
            type="button"
            onClick={() => {
              setActiveSection('forum');
              setSelectedThreadId(null);
            }}
            style={{
              textAlign: 'left',
              padding: '10px 14px',
              borderRadius: '8px',
              border: 'none',
              cursor: 'pointer',
              fontWeight: 600,
              background: activeSection === 'forum' ? '#DC2626' : 'transparent',
              color: '#F8FAFC',
            }}
          >
            Forum
          </button>
          {userRole === 'SUPER_ADMIN' && (
            <button
              type="button"
              onClick={() => {
                setActiveSection('tenants');
                setSelectedThreadId(null);
                setSelectedTenant(null);
                setIsCreatingTenant(false);
              }}
              style={{
                textAlign: 'left',
                padding: '10px 14px',
                borderRadius: '8px',
                border: 'none',
                cursor: 'pointer',
                fontWeight: 600,
                background: activeSection === 'tenants' ? '#DC2626' : 'transparent',
                color: '#F8FAFC',
              }}
            >
              Tenants
            </button>
          )}
          <button
            type="button"
            onClick={() => {
              setActiveSection('reports');
              setSelectedThreadId(null);
            }}
            style={{
              textAlign: 'left',
              padding: '10px 14px',
              borderRadius: '8px',
              border: 'none',
              cursor: 'pointer',
              fontWeight: 600,
              background: activeSection === 'reports' ? '#DC2626' : 'transparent',
              color: '#F8FAFC',
            }}
          >
            Reports
          </button>
        </aside>

        {/* Main Content Area */}
        <main style={{ flex: 1, padding: '32px', maxWidth: '1280px', margin: '0 auto', width: '100%' }}>
          <Suspense fallback={<div style={{ color: '#94A3B8', fontSize: '14px' }}>Loading module...</div>}>
            {activeSection === 'reports' ? (
              <ReportGenerator
                tenantId={activeTenantContextId !== 'all' ? activeTenantContextId : undefined}
              />
            ) : activeSection === 'tenants' && userRole === 'SUPER_ADMIN' ? (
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
                    setTenants((prev) =>
                      prev?.map((t) => (t.id === updated.id ? updated : t))
                    );
                  }}
                />
              ) : (
                <TenantList
                  tenants={tenants}
                  onCreateTenant={() => setIsCreatingTenant(true)}
                  onSelectTenant={(tenant) => setSelectedTenant(tenant)}
                />
              )
            ) : activeSection === 'forum' ? (
              selectedThreadId ? (
                <ForumThreadDetail
                  threadId={selectedThreadId}
                  onBack={() => setSelectedThreadId(null)}
                />
              ) : (
                <ForumThreadList onSelectThread={(id) => setSelectedThreadId(id)} />
              )
            ) : (
              <>
                {/* Metric Cards */}
              <div
                style={{
                  display: 'grid',
                  gridTemplateColumns: 'repeat(auto-fit, minmax(260px, 1fr))',
                  gap: '20px',
                  marginBottom: '32px',
                }}
              >
                <div
                  style={{
                    background: '#1E293B',
                    borderRadius: '16px',
                    padding: '24px',
                    border: '1px solid rgba(255, 255, 255, 0.08)',
                  }}
                >
                  <div style={{ color: '#94A3B8', fontSize: '14px', marginBottom: '8px' }}>
                    Universal Emergency QRs
                  </div>
                  <div style={{ fontSize: '32px', fontWeight: 800, color: '#F8FAFC' }}>Active</div>
                  <div style={{ fontSize: '12px', color: '#38BDF8', marginTop: '6px' }}>
                    256-bit AES Encrypted Medical QR Data
                  </div>
                </div>

                <div
                  style={{
                    background: '#1E293B',
                    borderRadius: '16px',
                    padding: '24px',
                    border: '1px solid rgba(255, 255, 255, 0.08)',
                  }}
                >
                  <div style={{ color: '#94A3B8', fontSize: '14px', marginBottom: '8px' }}>
                    Statutory Helplines
                  </div>
                  <div style={{ fontSize: '28px', fontWeight: 800, color: '#F8FAFC' }}>
                    112 / 108 / 100
                  </div>
                  <div style={{ fontSize: '12px', color: '#4ADE80', marginTop: '6px' }}>
                    National Emergency Integration Enabled
                  </div>
                </div>

                <div
                  style={{
                    background: '#1E293B',
                    borderRadius: '16px',
                    padding: '24px',
                    border: '1px solid rgba(255, 255, 255, 0.08)',
                  }}
                >
                  <div style={{ color: '#94A3B8', fontSize: '14px', marginBottom: '8px' }}>
                    Local Docker Services
                  </div>
                  <div style={{ fontSize: '20px', fontWeight: 700, color: '#F8FAFC' }}>
                    FastAPI + Postgres + Redis
                  </div>
                  <div style={{ fontSize: '12px', color: '#A855F7', marginTop: '6px' }}>
                    Docker Compose Orchestrated
                  </div>
                </div>
              </div>

              {/* Informational Panel */}
              <section
                style={{
                  background: '#1E293B',
                  borderRadius: '16px',
                  padding: '28px',
                  border: '1px solid rgba(255, 255, 255, 0.08)',
                }}
              >
                <h2 style={{ fontSize: '20px', fontWeight: 700, marginTop: 0, marginBottom: '12px' }}>
                  Emergency Response & ICE Audit Logs
                </h2>
                <p style={{ color: '#94A3B8', fontSize: '14px', lineHeight: 1.6, marginBottom: '20px' }}>
                  This administration portal monitors emergency QR interactions, statutory helpline alerts,
                  and community forum moderation under the India Digital Personal Data Protection Act (DPDPA 2023).
                </p>

                <div
                  style={{
                    border: '1px dashed rgba(255, 255, 255, 0.15)',
                    borderRadius: '12px',
                    padding: '24px',
                    textAlign: 'center',
                    color: '#64748B',
                  }}
                >
                  <p style={{ margin: 0, fontSize: '14px' }}>
                    Ready for local dispatch telemetry. Start backend API on <code>http://localhost:8000</code> or open
                    the <strong>Forum</strong> tab in the sidebar to moderate community threads.
                  </p>
                </div>
              </section>
            </>
            )}
          </Suspense>
        </main>
      </div>

      {/* Footer */}
      <footer
        style={{
          borderTop: '1px solid rgba(255, 255, 255, 0.08)',
          padding: '20px 32px',
          textAlign: 'center',
          fontSize: '12px',
          color: '#64748B',
        }}
      >
        © 2026 Golden Hour Safety Platform. Universal Emergency QR & ICE System.
      </footer>
    </div>
  );
}
